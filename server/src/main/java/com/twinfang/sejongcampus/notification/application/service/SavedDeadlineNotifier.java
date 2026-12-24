package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.SavedDeadlineRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.SavedDeadlineRepository.SavedDeadline;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
class SavedDeadlineNotifier {

  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("M월 d일");

  private final SavedDeadlineRepository savedDeadlineRepository;
  private final NotificationSender notificationSender;

  void notifyClosing(LocalDate today, Map<UUID, NotificationSetting> settings) {
    LocalDate tomorrow = today.plusDays(1);
    savedDeadlineRepository.findClosingOn(List.of(tomorrow, today.plusDays(3))).stream()
        .filter(saved -> settings.containsKey(saved.memberId()))
        .filter(saved -> settings.get(saved.memberId()).isOn(saved.applyEnd().equals(tomorrow)
            ? NotificationKind.SAVED_DEADLINE_1_DAY : NotificationKind.SAVED_DEADLINE_3_DAYS))
        .collect(Collectors.groupingBy(SavedDeadline::memberId))
        .forEach((memberId, closing) -> sendClosing(memberId, closing, today));
  }

  private void sendClosing(UUID memberId, List<SavedDeadline> closing, LocalDate today) {
    long tomorrow = closing.stream().filter(saved -> saved.applyEnd().equals(today.plusDays(1))).count();
    long later = closing.size() - tomorrow;
    String title;
    String body;
    if (closing.size() == 1) {
      title = tomorrow == 1 ? "내일 마감돼요" : "3일 뒤 마감돼요";
      body = closing.getFirst().title();
    } else {
      title = "저장한 공지 %d개가 곧 마감돼요".formatted(closing.size());
      body = tomorrow == 0 ? "모두 3일 뒤 마감돼요."
          : later == 0 ? "모두 내일 마감돼요." : "내일 %d개, 3일 뒤 %d개예요.".formatted(tomorrow, later);
    }
    notificationSender.send(memberId, NotificationMessage.ofNotices(NotificationDomain.SAVED_NOTICE, "DEADLINE:" + today, title, body, noticeIds(closing)));
  }

  // 알림을 꺼 둔 학생의 것도 알린 것으로 적어, 나중에 켰을 때 지난 변경이 몰려오지 않게 한다
  void notifyChanged(LocalDate today, String slot, Map<UUID, NotificationSetting> settings) {
    savedDeadlineRepository.findChanged(today).stream()
        .collect(Collectors.groupingBy(SavedDeadline::memberId))
        .forEach((memberId, changed) -> {
          NotificationSetting setting = settings.get(memberId);
          if (setting != null && setting.isOn(NotificationKind.SAVED_DEADLINE_CHANGED)) {
            sendChanged(memberId, changed, slot);
          }
          changed.forEach(savedDeadlineRepository::markKnown);
        });
  }

  private void sendChanged(UUID memberId, List<SavedDeadline> changed, String slot) {
    SavedDeadline first = changed.getFirst();
    boolean single = changed.size() == 1;
    String title = single && first.knownApplyEnd() == null ? "저장한 공지의 마감일이 나왔어요" : "저장한 공지의 마감일이 바뀌었어요";
    String body = single ? "%s까지예요. %s".formatted(first.applyEnd().format(DAY), first.title())
        : "공지 %d개의 마감일을 확인해 보세요.".formatted(changed.size());
    notificationSender.send(memberId, NotificationMessage.ofNotices(NotificationDomain.SAVED_NOTICE, "DEADLINE_CHANGED:" + slot, title, body, noticeIds(changed)));
  }

  private List<UUID> noticeIds(List<SavedDeadline> deadlines) {
    return deadlines.stream().map(SavedDeadline::noticeId).toList();
  }
}
