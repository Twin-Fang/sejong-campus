package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.Reminder;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 내일 열리는 동아리 행사를 알린다 */
@Component
@RequiredArgsConstructor
class ClubEventNotifier {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm").withZone(SEOUL);

  private final ClubEventRepository clubEventRepository;
  private final NotificationSender notificationSender;

  private record Screen(UUID eventId, UUID clubId) {
  }

  void notifyStarting(LocalDate day, Map<UUID, NotificationSetting> settings) {
    clubEventRepository.findReminders(day.atStartOfDay(SEOUL).toInstant(), day.plusDays(1).atStartOfDay(SEOUL).toInstant()).stream()
        .filter(it -> settings.containsKey(it.memberId()) && settings.get(it.memberId()).isOn(NotificationKind.CLUB_EVENT))
        .collect(Collectors.groupingBy(it -> new Screen(it.eventId(), it.clubId())))
        .values().forEach(reminders -> send(day, reminders));
  }

  private void send(LocalDate day, List<Reminder> reminders) {
    Reminder event = reminders.getFirst();
    String body = Stream.of(event.name(), TIME.format(event.startsAt()), event.place()).filter(Objects::nonNull).collect(Collectors.joining(" · "));
    notificationSender.send(reminders.stream().map(Reminder::memberId).toList(), NotificationMessage.of(NotificationKind.CLUB_EVENT.getDomain(),
        "CLUB_EVENT_TOMORROW:" + event.eventId() + ":" + day, event.hostName() + " 행사가 내일이에요", body,
        "/clubs/" + event.clubId() + "/events/" + event.eventId()));
  }
}
