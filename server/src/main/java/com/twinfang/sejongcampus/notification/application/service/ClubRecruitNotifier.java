package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.SavedRecruit;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
class ClubRecruitNotifier {

  private static final int CLOSING_DAYS = 3;

  private final ClubMemberRepository clubMemberRepository;
  private final NotificationSender notificationSender;

  void notifyRecruits(LocalDate today, Map<UUID, NotificationSetting> settings) {
    clubMemberRepository.findRecruitsToNotify(today, today.plusDays(CLOSING_DAYS)).stream()
        .filter(recruit -> settings.containsKey(recruit.memberId()))
        .filter(recruit -> settings.get(recruit.memberId()).isOn(kindOf(recruit, today)))
        .collect(Collectors.groupingBy(SavedRecruit::memberId))
        .forEach((memberId, recruits) -> send(memberId, recruits, today));
  }

  private void send(UUID memberId, List<SavedRecruit> recruits, LocalDate today) {
    SavedRecruit first = recruits.getFirst();
    String title = recruits.size() == 1 ? "%s 모집이 %s".formatted(first.clubName(), when(first, today))
        : "저장한 동아리의 모집 %d건을 확인해 보세요".formatted(recruits.size());
    String body = recruits.size() == 1 ? "동아리에서 지원 방법을 확인해 보세요."
        : recruits.stream().map(recruit -> recruit.clubName() + " " + when(recruit, today)).collect(Collectors.joining(", "));
    notificationSender.send(memberId, NotificationMessage.of(NotificationDomain.CLUB, "CLUB_RECRUIT:" + today, title, body, "/clubs/mine"));
  }

  private NotificationKind kindOf(SavedRecruit recruit, LocalDate today) {
    if (today.equals(recruit.endsOn()) || closesAtMidnight(recruit, today)) {
      return NotificationKind.CLUB_RECRUIT_TODAY;
    }
    return today.equals(recruit.startsOn()) ? NotificationKind.CLUB_RECRUIT_START : NotificationKind.CLUB_RECRUIT_3_DAYS;
  }

  // 0시 마감은 그날 아침이면 이미 끝나 전날 알린다
  private boolean closesAtMidnight(SavedRecruit recruit, LocalDate today) {
    return today.plusDays(1).equals(recruit.endsOn()) && LocalTime.MIDNIGHT.equals(recruit.endsTime());
  }

  private String when(SavedRecruit recruit, LocalDate today) {
    return switch (kindOf(recruit, today)) {
      case CLUB_RECRUIT_TODAY -> closesAtMidnight(recruit, today) ? "내일 00:00에 마감돼요" : "오늘 마감돼요";
      case CLUB_RECRUIT_START -> recruit.started() ? "오늘 시작했어요" : "오늘 시작해요";
      default -> "3일 뒤 마감돼요";
    };
  }
}
