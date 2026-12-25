package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notice.application.dto.response.UpcomingNoticeResponse;
import com.twinfang.sejongcampus.notice.application.service.UpcomingNoticeService;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
class UpcomingNoticeNotifier {

  private static final int DAYS_BEFORE = 3;
  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("M월 d일");

  private final UpcomingNoticeService upcomingNoticeService;
  private final NotificationSender notificationSender;

  // 작년에 올라온 날의 3일 전에 한 번 알린다
  List<UpcomingNoticeResponse> findToNotify(LocalDate today) {
    return upcomingNoticeService.getUpcomingNotices().stream()
        .filter(upcoming -> upcoming.postedDates().getFirst().plusYears(1).equals(today.plusDays(DAYS_BEFORE)))
        .toList();
  }

  // 올해 날짜는 단정하지 않고 지난 기록만 말한다
  void send(List<UUID> memberIds, List<UpcomingNoticeResponse> upcoming, LocalDate today) {
    UpcomingNoticeResponse first = upcoming.getFirst();
    String body = upcoming.size() == 1
        ? "%s, 작년에는 %s에 올라왔어요.".formatted(first.name(), first.postedDates().getFirst().format(DAY))
        : "작년 이맘때 올라온 공지 %d개를 미리 확인해 보세요.".formatted(upcoming.size());
    notificationSender.send(memberIds, NotificationMessage.ofNotices(NotificationDomain.ACADEMIC, "UPCOMING_NOTICE:" + today,
        "곧 올라올 수 있는 공지예요", body, upcoming.stream().map(UpcomingNoticeResponse::id).toList()));
  }
}
