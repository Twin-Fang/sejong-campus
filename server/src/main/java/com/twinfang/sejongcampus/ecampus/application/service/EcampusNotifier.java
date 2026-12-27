package com.twinfang.sejongcampus.ecampus.application.service;

import com.twinfang.sejongcampus.ecampus.core.DueTask;
import com.twinfang.sejongcampus.ecampus.core.NewPost;
import com.twinfang.sejongcampus.ecampus.core.PostKind;
import com.twinfang.sejongcampus.ecampus.core.TaskKind;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusCollectRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 내 과목 알림. 새 글, 마감, 다시 연결 */
@Component
@RequiredArgsConstructor
class EcampusNotifier {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 밤에 직접 다시 확인한 회원이 찾은 글은 아침에 알린다
  private static final LocalTime MORNING = LocalTime.of(7, 0);
  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("M월 d일 (E)", Locale.KOREAN);
  private static final int MAX_NAME = 20;
  private static final int MAX_BODY_TITLE = 80;

  private record PostGroup(UUID memberId, long courseId, PostKind kind) {
  }

  private record TaskGroup(UUID memberId, long courseId, TaskKind kind, LocalDate day, UUID assignmentId) {
  }

  private final EcampusCollectRepository repository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  // 두 곳에서 함께 불러도 같은 글을 두 번 묶지 않게 차례로 한다
  synchronized void sendNewPosts() {
    List<UUID> waiting = LocalTime.now(SEOUL).isBefore(MORNING) ? List.of() : repository.findWaitingPosts();
    if (waiting.isEmpty()) {
      return;
    }
    Map<UUID, NotificationSetting> settings = notificationSettingService.findReceivers();
    repository.findNewPosts().stream().filter(post -> waiting.contains(post.id()))
        .collect(Collectors.groupingBy(post -> new PostGroup(post.memberId(), post.courseId(), post.kind()), LinkedHashMap::new, Collectors.toList()))
        .forEach((group, posts) -> {
          NotificationSetting setting = settings.get(group.memberId());
          if (setting != null && setting.isOn(group.kind() == PostKind.NOTICE ? NotificationKind.COURSE_NOTICE : NotificationKind.COURSE_MATERIAL)) {
            sendPosts(group, posts);
          }
        });
    repository.markNotified(waiting);
  }

  private void sendPosts(PostGroup group, List<NewPost> posts) {
    NewPost first = posts.getFirst();
    boolean notice = group.kind() == PostKind.NOTICE;
    String course = shorten(first.courseName(), MAX_NAME), label = notice ? "공지" : "자료", title = shorten(first.title(), MAX_BODY_TITLE);
    boolean single = posts.size() == 1;
    String path = "/courses/" + group.courseId() + (single ? "/posts/" + first.id() : notice ? "/notices" : "/materials");
    notificationSender.send(group.memberId(), NotificationMessage.of(NotificationDomain.COURSE, "COURSE_%s:%s".formatted(group.kind(), first.id()),
        single ? "%s에 새 %s가 올라왔어요".formatted(course, label) : "%s에 새 %s %d개가 올라왔어요".formatted(course, label, posts.size()),
        single ? title : "%s 외 %d개".formatted(title, posts.size() - 1), path));
  }

  void sendDue(List<DueTask> tasks, LocalDate today, Map<UUID, NotificationSetting> settings) {
    // 과제는 하나씩, 같은 날 마감인 같은 과목의 영상은 하나로 묶어 알린다
    tasks.stream().collect(Collectors.groupingBy(task -> new TaskGroup(task.memberId(), task.courseId(), task.kind(), dueDay(task),
            task.kind() == TaskKind.ASSIGNMENT ? task.id() : null), LinkedHashMap::new, Collectors.toList()))
        .forEach((group, due) -> {
          NotificationSetting setting = settings.get(group.memberId());
          if (setting != null && setting.isOn(group.kind() == TaskKind.ASSIGNMENT ? NotificationKind.COURSE_ASSIGNMENT : NotificationKind.COURSE_VIDEO)) {
            sendDue(group, due, ChronoUnit.DAYS.between(today, group.day()));
          }
        });
  }

  private void sendDue(TaskGroup group, List<DueTask> due, long daysLeft) {
    DueTask first = due.getFirst();
    String when = daysLeft == 0 ? "오늘까지" : daysLeft == 1 ? "내일까지" : daysLeft + "일 안에";
    String what = group.kind() == TaskKind.ASSIGNMENT ? "낼 과제가" : "볼 영상이";
    String name = due.size() == 1 ? shorten(first.title(), MAX_BODY_TITLE) + " · " : "";
    // 마감이 바뀌면 key도 바뀌어 새 마감으로 다시 알린다
    notificationSender.send(group.memberId(), NotificationMessage.of(NotificationDomain.COURSE,
        "COURSE_DUE:%s:%s:%s:%d".formatted(group.kind(), group.assignmentId() == null ? group.courseId() : group.assignmentId(), first.endsAt(), daysLeft),
        "%s %s %s있어요".formatted(when, what, due.size() == 1 ? "" : due.size() + "개 "),
        "%s · %s%s %s까지".formatted(shorten(first.courseName(), MAX_NAME), name, group.day().format(DAY), dueTime(first)),
        "/courses/" + group.courseId()));
  }

  void sendReconnect(UUID memberId) {
    NotificationSetting setting = notificationSettingService.findReceivers().get(memberId);
    if (setting != null && setting.isOn(NotificationDomain.COURSE)) {
      notificationSender.send(memberId, NotificationMessage.of(NotificationDomain.COURSE, "COURSE_RECONNECT:" + LocalDateTime.now(SEOUL),
          "학교 비밀번호를 다시 알려 주세요", "비밀번호를 넣으면 과목 공지와 마감을 다시 알려 드려요.", "/courses"));
    }
  }

  /** 자정에 끝나는 할 일은 전날까지다 */
  static LocalDate dueDay(DueTask task) {
    return LocalDateTime.ofInstant(task.endsAt(), SEOUL).minusSeconds(1).toLocalDate();
  }

  private static String dueTime(DueTask task) {
    LocalTime time = LocalTime.ofInstant(task.endsAt(), SEOUL);
    return time.equals(LocalTime.MIDNIGHT) ? "24:00" : time.format(DateTimeFormatter.ofPattern("HH:mm"));
  }

  private static String shorten(String text, int max) {
    return text.length() > max ? text.substring(0, max) + "…" : text;
  }
}
