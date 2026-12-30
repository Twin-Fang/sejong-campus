package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.PendingResponse;
import com.twinfang.sejongcampus.admin.application.service.PendingService;
import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 처리할 일과 챙길 설정을 아침에 한 번 모아 알린다. 없으면 보내지 않는다 */
@Component
@RequiredArgsConstructor
class DailyAdminAlerter {

  private static final String ZONE = "Asia/Seoul";

  private final PendingService pendingService;
  private final SetupChecker setupChecker;
  private final NotificationRepository notificationRepository;
  private final AdminAlertSender adminAlertSender;

  private record Pending(String label, long count) {
  }

  // 9시에 서버를 배포하고 있어도 빠뜨리지 않게 몇 시간 동안 확인하고, 보낸 날은 다시 보내지 않는다
  @Async
  @Scheduled(cron = "${app.admin-alert.daily-cron:0 0/10 9-11 * * *}", zone = ZONE)
  void sendDaily() {
    sendDaily(LocalDate.now(ZoneId.of(ZONE)));
  }

  void sendDaily(LocalDate today) {
    String key = "ADMIN_DAILY:" + today;
    if (notificationRepository.isFinished(key)) {
      return;
    }
    List<Pending> pending = toPending(pendingService.getPending());
    List<String> setups = setupChecker.findToRemind(today);
    if (!pending.isEmpty() || !setups.isEmpty()) {
      adminAlertSender.send(toAlert(pending, setups));
    }
    notificationRepository.finish(key);
  }

  private AdminAlert toAlert(List<Pending> pending, List<String> setups) {
    long count = pending.stream().mapToLong(Pending::count).sum();
    String title = setups.isEmpty() ? "처리할 일이 %d건 있어요".formatted(count)
        : pending.isEmpty() ? "챙길 설정이 %d개 있어요".formatted(setups.size())
        : "처리할 일 %d건, 챙길 설정 %d개가 있어요".formatted(count, setups.size());
    String body = String.join("\n", Stream.concat(
        pending.stream().map(it -> "%s %d건".formatted(it.label(), it.count())), setups.stream()).toList());
    return new AdminAlert(title, body, "/admin");
  }

  private List<Pending> toPending(PendingResponse it) {
    return Stream.of(new Pending("문의", it.inquiries()), new Pending("커뮤니티 신고", it.communityReports()),
        new Pending("채팅 신고", it.chatReports()), new Pending("피드 신고", it.feedReports()),
        new Pending("AI 답변 신고", it.answerReports()), new Pending("강의평 신고", it.courseReviewReports()),
        new Pending("족보 신고", it.examReports()), new Pending("족보 환불 요청", it.examRefunds()), new Pending("프로필 신고", it.profileReports()),
        new Pending("의심 공지", it.noticeReviews()), new Pending("동아리 운영진 신청", it.clubApplications()),
        new Pending("동아리 회장단의 새 메시지", it.clubLeaderMessages()), new Pending("학생의 새 답장", it.supportReplies()),
        new Pending("세종 앱 모음 신청", it.showcaseApplications()), new Pending("이모티콘 신청", it.emoticonApplications()),
        new Pending("학생 소식 신청", it.studentNewsApplications()), new Pending("학생 소식 신고", it.studentNewsReports()),
        new Pending("학교 주변 신고", it.shopReports()), new Pending("퀴즈 신고", it.quizReports()),
        new Pending("건물이 없는 행사", it.eventsWithoutBuilding()))
        .filter(pending -> pending.count() > 0).toList();
  }
}
