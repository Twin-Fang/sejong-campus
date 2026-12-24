package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.SavedRecruit;
import com.twinfang.sejongcampus.notification.core.NotificationOption;
import com.twinfang.sejongcampus.notification.core.NotificationType;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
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
        .filter(recruit -> settings.get(recruit.memberId()).isOn(NotificationOption.CLUB_RECRUIT))
        .collect(Collectors.groupingBy(SavedRecruit::memberId))
        .forEach((memberId, recruits) -> send(memberId, recruits, today));
  }

  private void send(UUID memberId, List<SavedRecruit> recruits, LocalDate today) {
    SavedRecruit first = recruits.getFirst();
    String title = recruits.size() == 1 ? "%s 모집이 %s".formatted(first.clubName(), when(first, today))
        : "저장한 동아리의 모집 %d건을 확인해 보세요".formatted(recruits.size());
    String body = recruits.size() == 1 ? "동아리에서 지원 방법을 확인해 보세요."
        : recruits.stream().map(recruit -> recruit.clubName() + " " + when(recruit, today)).collect(Collectors.joining(", "));
    notificationSender.send(memberId, NotificationType.CLUB_RECRUIT, "CLUB_RECRUIT:" + today, title, body, List.of());
  }

  private String when(SavedRecruit recruit, LocalDate today) {
    if (today.equals(recruit.endsOn())) {
      return "오늘 마감돼요";
    }
    return today.equals(recruit.startsOn()) ? "오늘 시작했어요" : "3일 뒤 마감돼요";
  }
}
