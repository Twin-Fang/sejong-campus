package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.DashboardResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.DashboardResponse.Daily;
import com.twinfang.sejongcampus.admin.infrastructure.client.ModelClient;
import com.twinfang.sejongcampus.admin.infrastructure.repository.DashboardRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class DashboardService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int DAYS = 14;

  private final MemberRepository memberRepository;
  private final NoticeRepository noticeRepository;
  private final DashboardRepository dashboardRepository;
  private final ModelClient modelClient;

  public DashboardResponse getDashboard() {
    LocalDate today = LocalDate.now(SEOUL);
    LocalDate from = today.minusDays(DAYS - 1);
    Map<LocalDate, Long> members = countByDate(
        memberRepository.findConsentedAtSince(from.atStartOfDay(SEOUL).toInstant()).stream()
            .map(consentedAt -> LocalDate.ofInstant(consentedAt, SEOUL)).toList());
    Map<LocalDate, Long> notices = countByDate(noticeRepository.findPublishedAtSince(from));
    Map<LocalDate, Long> visitors = dashboardRepository.countVisitors(from);
    Map<LocalDate, Long> questions = dashboardRepository.countQuestions(from);
    List<Daily> daily = from.datesUntil(today.plusDays(1))
        .map(date -> new Daily(date, members.getOrDefault(date, 0L), notices.getOrDefault(date, 0L),
            visitors.getOrDefault(date, 0L), questions.getOrDefault(date, 0L)))
        .toList();
    return new DashboardResponse(memberRepository.countByConsentedAtIsNotNull(), members.getOrDefault(today, 0L),
        noticeRepository.count(),
        noticeRepository.countByCreatedAtGreaterThanEqual(today.atStartOfDay(SEOUL).toInstant()),
        dashboardRepository.countSuspendedStudents(), noticeRepository.findLastCollectedAt(), modelClient.isUp(), daily);
  }

  private Map<LocalDate, Long> countByDate(List<LocalDate> dates) {
    return dates.stream().collect(Collectors.groupingBy(Function.identity(), Collectors.counting()));
  }
}
