package com.twinfang.sejongcampus.todo.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.friend.application.service.FriendService;
import com.twinfang.sejongcampus.friend.core.FriendRelation;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.todo.application.dto.response.FriendTodoDayResponse.Category;
import com.twinfang.sejongcampus.todo.application.dto.response.FriendTodoDayResponse.Todo;
import com.twinfang.sejongcampus.todo.application.dto.response.FriendTodoDayResponse;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoFriendResponse;
import com.twinfang.sejongcampus.todo.infrastructure.repository.FriendTodoRepository.DayRow;
import com.twinfang.sejongcampus.todo.infrastructure.repository.FriendTodoRepository.DoneCount;
import com.twinfang.sejongcampus.todo.infrastructure.repository.FriendTodoRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 친구가 공개한 할 일을 보고 응원한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class FriendTodoService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final FriendTodoRepository friendTodoRepository;
  private final FriendService friendService;
  private final MemberService memberService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public List<TodoFriendResponse> getFriends(UUID memberId) {
    List<FriendResponse> friends = friendService.findReachable(memberId, friendService.findFriendIds(memberId));
    if (friends.isEmpty()) {
      return List.of();
    }
    Map<UUID, Integer> doneCounts = friendTodoRepository.countDone(friends.stream().map(FriendResponse::memberId).toList(), LocalDate.now(SEOUL))
        .stream().collect(Collectors.toMap(DoneCount::memberId, DoneCount::count));
    return friends.stream().map(friend -> new TodoFriendResponse(friend.memberId(), friend.name(), friend.admissionYear(), friend.major(),
        friend.avatar(), friend.photoUrl(), doneCounts.getOrDefault(friend.memberId(), 0))).toList();
  }

  @Transactional(readOnly = true)
  public FriendTodoDayResponse getDay(UUID memberId, UUID friendId, LocalDate day) {
    TodoService.requireSupported(day);
    if (!isFriend(memberId, friendId)) {
      throw new CustomException(ErrorCode.TODO_FRIEND_ONLY);
    }
    Map<UUID, List<Todo>> todos = friendTodoRepository.findDay(friendId, memberId, day).stream().collect(Collectors.groupingBy(
        DayRow::categoryId, Collectors.mapping(row -> new Todo(row.id(), row.content(), row.done(), row.cheered()), Collectors.toList())));
    return new FriendTodoDayResponse(day, friendTodoRepository.findCategories(friendId).stream()
        .map(it -> new Category(it.id(), it.name(), it.tone(), todos.getOrDefault(it.id(), List.of()))).toList());
  }

  /** 볼 수 없는 할 일과 없는 할 일, 하지 않은 할 일을 구분해 알리지 않는다 */
  public void cheer(UUID memberId, UUID todoId, LocalDate day) {
    TodoService.requireSupported(day);
    UUID ownerId = friendTodoRepository.findDoneOwner(todoId, day).filter(owner -> isFriend(memberId, owner))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (friendTodoRepository.cheer(todoId, day, memberId)) {
      // 응원과 취소를 되풀이해도 한 할 일의 알림은 하루에 한 번만 간다
      eventPublisher.publishEvent(new NotificationRequested(ownerId, NotificationKind.TODO_CHEER,
          NotificationKind.TODO_CHEER + ":" + memberId + ":" + todoId + ":" + LocalDate.now(SEOUL),
          memberService.getMember(memberId).getName() + " 님이 내 할 일을 응원했어요", "할 일을 열어 확인해 보세요.", "/todos"));
    }
  }

  public void cancelCheer(UUID memberId, UUID todoId, LocalDate day) {
    TodoService.requireSupported(day);
    friendTodoRepository.cancelCheer(todoId, day, memberId);
  }

  // 차단한 사이와 이용이 정지된 학생은 친구여도 빠진다
  private boolean isFriend(UUID memberId, UUID otherId) {
    return friendService.findReachable(memberId, List.of(otherId)).stream().anyMatch(other -> other.relation() == FriendRelation.FRIEND);
  }
}
