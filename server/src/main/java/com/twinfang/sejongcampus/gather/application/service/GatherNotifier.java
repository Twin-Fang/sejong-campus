package com.twinfang.sejongcampus.gather.application.service;

import com.twinfang.sejongcampus.gather.application.dto.response.GatherSummaryResponse;
import com.twinfang.sejongcampus.gather.core.GatherType;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository.Participant;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository.Reminder;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * 같이 하기의 앱 알림. 커밋한 뒤에 보낸다. 같은 key로는 한 번만 가므로, 글쓴이가 누군가를 내보내 자리가 다시 열리면 그 뒤의 소식은 새로 알리게 key에 회차를 붙인다
 */
@Component
@RequiredArgsConstructor
class GatherNotifier {

  private static final Duration REMIND_BEFORE = Duration.ofMinutes(30);
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm").withZone(SEOUL);

  private final ApplicationEventPublisher eventPublisher;
  private final GatherRepository gatherRepository;

  // 지원과 취소를 되풀이해도 한 학생에 한 번만 알린다. 글쓴이가 누군가를 내보낸 뒤에는 다시 한 번 알린다
  void applied(UUID authorId, GatherSummaryResponse item, UUID applicantId) {
    send(authorId, "APPLIED:" + item.id() + ":" + applicantId + round(item), "지원한 학생이 있어요", item);
  }

  void joined(UUID authorId, GatherSummaryResponse item, UUID memberId) {
    send(authorId, "JOINED:" + item.id() + ":" + memberId + round(item), "함께할 학생이 들어왔어요", item);
  }

  // 학생이 스스로 나간 자리가 다시 차거나 글쓴이가 인원을 늘린 뒤 다시 차도 알린다. 같은 학생이 나갔다 들어오기를 되풀이하면 하루에 한 번만 알린다
  void full(UUID authorId, GatherSummaryResponse item, UUID lastMemberId) {
    send(authorId, "FULL:" + item.id() + ":" + lastMemberId + ":" + item.capacity() + ":" + LocalDate.now(SEOUL).toEpochDay() + round(item),
        "인원이 모두 모였어요", item);
  }

  // 취소했다가 다시 지원해 고르면 또 알린다
  void selected(UUID memberId, GatherSummaryResponse item) {
    send(memberId, "SELECTED:" + item.id() + ":" + UUID.randomUUID(), "글쓴이가 나를 골랐어요. 이제 함께해요", item);
  }

  // 자리가 다시 열린 뒤에 새로 지원한 학생에게는 다시 알리고, 이미 알린 채로 기다리던 학생에게는 두 번 알리지 않게 지원한 때의 회차를 쓴다
  void notSelected(List<Participant> waiting, GatherSummaryResponse item) {
    List<Instant> removals = gatherRepository.findRemovalTimes(item.id());
    waiting.stream().collect(Collectors.groupingBy(it -> suffix(removals.stream().filter(it.createdAt()::isAfter).count()),
            Collectors.mapping(Participant::memberId, Collectors.toList())))
        .forEach((round, memberIds) -> eventPublisher.publishEvent(new GroupNotificationRequested(memberIds, NotificationKind.GATHER_UPDATE,
            "GATHER_NOT_SELECTED:" + item.id() + round, "지원한 글이 모집을 마쳤어요", item.title(), path(item.id()))));
  }

  // 풀어 준 뒤에 다시 내보내면 또 알린다
  void removed(UUID memberId, GatherSummaryResponse item, long removalId) {
    send(memberId, "REMOVED:" + item.id() + ":" + removalId, "글쓴이가 나를 내보냈어요. 채팅방에서도 나왔어요", item);
  }

  void restored(UUID memberId, GatherSummaryResponse item, long removalId) {
    send(memberId, "RESTORED:" + item.id() + ":" + removalId, "이제 이 글에 다시 " + (item.approval() ? "지원" : "참여") + "할 수 있어요", item);
  }

  /** 만나기 30분 전에 글쓴이와 함께하는 학생에게 알린다 */
  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1M")
  @Transactional
  public void remind() {
    gatherRepository.takeReminders(Instant.now().plus(REMIND_BEFORE)).forEach(this::remind);
  }

  private void remind(Reminder reminder) {
    String time = TIME.format(reminder.deadline());
    String title = reminder.type() == GatherType.TAXI ? time + "에 택시가 떠나요" : time + "에 만나요";
    eventPublisher.publishEvent(new GroupNotificationRequested(reminder.memberIds(), NotificationKind.GATHER_SOON,
        "GATHER_SOON:" + reminder.postId() + ":" + reminder.deadline().getEpochSecond(), title, reminder.title() + " · " + reminder.place(),
        path(reminder.postId())));
  }

  private String round(GatherSummaryResponse item) {
    return suffix(gatherRepository.findRemovalTimes(item.id()).size());
  }

  private String suffix(long removals) {
    return removals == 0 ? "" : ":" + removals;
  }

  private void send(UUID memberId, String key, String title, GatherSummaryResponse item) {
    eventPublisher.publishEvent(new NotificationRequested(memberId, NotificationKind.GATHER_UPDATE, "GATHER_" + key, title, item.title(),
        path(item.id())));
  }

  static String path(UUID postId) {
    return "/community/gather/" + postId;
  }
}
