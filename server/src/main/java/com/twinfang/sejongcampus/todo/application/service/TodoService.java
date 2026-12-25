package com.twinfang.sejongcampus.todo.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusTaskResponse;
import com.twinfang.sejongcampus.ecampus.application.service.EcampusService;
import com.twinfang.sejongcampus.meet.application.service.MeetService;
import com.twinfang.sejongcampus.todo.application.dto.request.TodoRequest;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoCountResponse;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoDayResponse.Category;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoDayResponse.Deadlines;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoDayResponse.Todo;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoDayResponse;
import com.twinfang.sejongcampus.todo.core.DeleteScope;
import com.twinfang.sejongcampus.todo.core.RepeatDays;
import com.twinfang.sejongcampus.todo.infrastructure.repository.TodoCategoryRepository;
import com.twinfang.sejongcampus.todo.infrastructure.repository.TodoRepository.DayRow;
import com.twinfang.sejongcampus.todo.infrastructure.repository.TodoRepository.TodoRow;
import com.twinfang.sejongcampus.todo.infrastructure.repository.TodoRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 내 할 일. 반복은 규칙 하나로 두고, 중간에 고치면 그 날을 기준으로 둘로 나눈다 */
@Service
@RequiredArgsConstructor
@Transactional
public class TodoService {

  private static final int MAX_RANGE_DAYS = 42;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final TodoCategoryService categoryService;
  private final TodoCategoryRepository categoryRepository;
  private final TodoRepository todoRepository;
  private final EcampusService ecampusService;
  private final MeetService meetService;

  public TodoDayResponse getDay(UUID memberId, LocalDate day) {
    requireSupported(day);
    boolean showDeadlines = categoryService.open(memberId);
    Map<UUID, List<Todo>> todos = todoRepository.findDay(memberId, day).stream()
        .collect(Collectors.groupingBy(DayRow::categoryId, Collectors.mapping(this::toTodo, Collectors.toList())));
    List<Category> categories = categoryRepository.findAll(memberId).stream()
        .map(it -> new Category(it.id(), it.name(), it.tone(), it.friendsVisible(), todos.getOrDefault(it.id(), List.of()))).toList();
    return new TodoDayResponse(day, categories, new Deadlines(ecampusService.getConnection(memberId).connected(), showDeadlines,
        showDeadlines ? findDeadlines(memberId, day, day) : List.of()), meetService.findConfirmed(memberId, day, day));
  }

  /** 할 일이 없는 날도 0으로 준다. 집현캠퍼스 마감을 보기로 했으면 함께 센다 */
  public List<TodoCountResponse> countDays(UUID memberId, LocalDate from, LocalDate to) {
    requireSupported(from);
    requireSupported(to);
    if (to.isBefore(from) || ChronoUnit.DAYS.between(from, to) >= MAX_RANGE_DAYS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    Map<LocalDate, TodoCountResponse> todos = todoRepository.countDays(memberId, from, to).stream()
        .collect(Collectors.toMap(TodoCountResponse::date, Function.identity()));
    Map<LocalDate, List<EcampusTaskResponse>> deadlines = !categoryService.open(memberId) ? Map.of()
        : findDeadlines(memberId, from, to).stream().collect(Collectors.groupingBy(task -> LocalDate.ofInstant(task.endsAt(), SEOUL)));
    return from.datesUntil(to.plusDays(1)).map(day -> {
      TodoCountResponse count = todos.getOrDefault(day, new TodoCountResponse(day, 0, 0));
      List<EcampusTaskResponse> tasks = deadlines.getOrDefault(day, List.of());
      int submitted = (int) tasks.stream().filter(task -> Boolean.TRUE.equals(task.done())).count();
      return new TodoCountResponse(day, count.total() + tasks.size(), count.done() + submitted);
    }).toList();
  }

  public UUID create(UUID memberId, TodoRequest request) {
    requireSupported(request.date());
    requireCategory(memberId, request.categoryId());
    int repeatDays = RepeatDays.toBits(request.repeatDays());
    return todoRepository.create(request.categoryId(), request.content().strip(), request.date(),
        repeatDays == RepeatDays.ONCE ? request.date() : null, repeatDays);
  }

  /** 반복이면 day부터 바꾸고 그 전의 기록은 둔다. 나누면 새 id가 생기므로 바뀐 할 일의 id를 돌려준다 */
  public UUID update(UUID memberId, UUID todoId, LocalDate day, TodoRequest request) {
    requireSupported(request.date());
    // 나누는 것과 이 날부터 지우는 것이 겹치면 새로 나뉜 뒤쪽이 남으므로 차례로 한다
    categoryRepository.lock(memberId);
    TodoRow before = requireMine(memberId, todoId, day);
    requireCategory(memberId, request.categoryId());
    boolean repeated = before.repeatDays() != RepeatDays.ONCE;
    // 앞으로 당기면 남겨 둔 지난 기록과 겹치고, 이미 끝난 반복은 끝난 날을 넘기면 그 뒤에 나눈 것과 겹친다
    if (repeated && (request.date().isBefore(day) || (before.endDate() != null && request.date().isAfter(before.endDate())))) {
      throw new CustomException(ErrorCode.TODO_REPEAT_DATE);
    }
    int repeatDays = RepeatDays.toBits(request.repeatDays());
    LocalDate endDate = repeatDays == RepeatDays.ONCE ? request.date() : repeated ? before.endDate() : null;
    UUID id = todoId;
    if (repeated && day.isAfter(before.startDate())) {
      id = todoRepository.create(request.categoryId(), request.content().strip(), request.date(), endDate, repeatDays);
      todoRepository.moveRecords(todoId, id, day);
      todoRepository.update(new TodoRow(todoId, before.seriesId(), before.categoryId(), before.content(), before.startDate(),
          day.minusDays(1), before.repeatDays()));
    } else {
      todoRepository.update(new TodoRow(todoId, before.seriesId(), request.categoryId(), request.content().strip(), request.date(), endDate, repeatDays));
      if (!repeated) {
        todoRepository.moveDone(todoId, request.date());
      }
    }
    if (repeatDays == RepeatDays.ONCE) {
      todoRepository.clearSkips(id);
    }
    todoRepository.deleteStrayDone(id);
    return id;
  }

  public void delete(UUID memberId, UUID todoId, LocalDate day, DeleteScope scope) {
    categoryRepository.lock(memberId);
    TodoRow todo = requireMine(memberId, todoId, day);
    if (scope == DeleteScope.FOLLOWING) {
      todoRepository.deleteFollowing(todo.seriesId(), day);
    } else if (todo.repeatDays() == RepeatDays.ONCE) {
      todoRepository.delete(todoId);
    } else {
      todoRepository.skip(todoId, day);
      todoRepository.reopen(todoId, day);
    }
  }

  public void complete(UUID memberId, UUID todoId, LocalDate day) {
    requireMine(memberId, todoId, day);
    todoRepository.complete(todoId, day);
  }

  public void reopen(UUID memberId, UUID todoId, LocalDate day) {
    requireMine(memberId, todoId, day);
    todoRepository.reopen(todoId, day);
  }

  /** DB가 담지 못하는 먼 날짜를 막는다 */
  static void requireSupported(LocalDate day) {
    if (day.getYear() < 2000 || day.getYear() > 2100) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
  }

  private TodoRow requireMine(UUID memberId, UUID todoId, LocalDate day) {
    requireSupported(day);
    return todoRepository.findMineForUpdate(todoId, memberId, day).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void requireCategory(UUID memberId, UUID categoryId) {
    if (!categoryRepository.holdMine(categoryId, memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private List<EcampusTaskResponse> findDeadlines(UUID memberId, LocalDate from, LocalDate to) {
    return ecampusService.getTasksDue(memberId, from.atStartOfDay(SEOUL).toInstant(), to.plusDays(1).atStartOfDay(SEOUL).toInstant());
  }

  private Todo toTodo(DayRow row) {
    return new Todo(row.id(), row.content(), RepeatDays.toDays(row.repeatDays()), row.done(), row.cheerCount());
  }
}
