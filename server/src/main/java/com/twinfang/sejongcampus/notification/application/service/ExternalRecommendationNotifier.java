package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.recommend.application.dto.response.ExternalRecommendationResponse;
import com.twinfang.sejongcampus.recommend.application.service.ExternalRecommendService;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

@Slf4j
@Component
@RequiredArgsConstructor
class ExternalRecommendationNotifier {

  private final ExternalRecommendService externalRecommendService;
  private final NotificationSender notificationSender;

  // 추천은 AI 비용이 들어, 오늘 새 글이 올라왔고 학생이 켠 분야만 고른다
  void send(UUID memberId, NotificationSetting setting, List<Notice> arrived, LocalDate today) {
    arrived.stream().collect(Collectors.groupingBy(notice -> kindOf(notice.getCategory()))).forEach((kind, notices) -> {
      if (setting.isOn(kind)) {
        send(memberId, kind.getDomain(), notices, today);
      }
    });
  }

  private NotificationKind kindOf(Interest category) {
    return category == Interest.CONTEST ? NotificationKind.EXTERNAL_CONTEST : NotificationKind.EXTERNAL_ACTIVITY;
  }

  private void send(UUID memberId, NotificationDomain domain, List<Notice> arrived, LocalDate today) {
    Set<UUID> arrivedIds = arrived.stream().map(Notice::getId).collect(Collectors.toSet());
    List<NoticeSummaryResponse> picks = arrived.stream().map(Notice::getCategory).distinct()
        .flatMap(category -> recommend(memberId, category))
        .map(ExternalRecommendationResponse::notice)
        .filter(notice -> arrivedIds.contains(notice.id()))
        .toList();
    if (picks.isEmpty()) {
      return;
    }
    String name = domain == NotificationDomain.CONTEST ? "공모전" : "대외활동";
    String body = picks.size() == 1 ? picks.getFirst().title() : "%s %d개를 골랐어요.".formatted(name, picks.size());
    notificationSender.send(memberId, NotificationMessage.ofNotices(domain, "EXTERNAL_" + domain + ":" + today,
        "나에게 맞는 %s이 새로 올라왔어요".formatted(name), body, picks.stream().map(NoticeSummaryResponse::id).toList()));
  }

  private Stream<ExternalRecommendationResponse> recommend(UUID memberId, Interest category) {
    try {
      return externalRecommendService.getRecommendations(memberId, category).stream();
    } catch (CustomException e) {
      log.warn("새 활동 추천을 만들지 못해 알리지 않습니다: {}", e.getErrorCode());
      return Stream.empty();
    }
  }
}
