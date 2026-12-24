package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.AcademicStanding;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.analysis.infrastructure.repository.NoticeAnalysisRepository;
import com.twinfang.sejongcampus.eligibility.core.EligibilityJudge;
import com.twinfang.sejongcampus.eligibility.core.Verdict;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.application.service.NoticeService;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 관심 분야와 키워드에 맞는 새 공지를 하루 한 번 묶어서 알린다
@Component
@RequiredArgsConstructor
class NewNoticeNotifier {

  private static final String KEYWORD_LABEL = "내 키워드";

  private final NoticeService noticeService;
  private final AcademicService academicService;
  private final NoticeAnalysisRepository noticeAnalysisRepository;
  private final NotificationSender notificationSender;

  Map<UUID, AnalysisResult> findAnalyses(List<Notice> notices) {
    return noticeAnalysisRepository.findByNoticeIdIn(notices.stream().map(Notice::getId).toList()).stream()
        .collect(Collectors.toMap(NoticeAnalysis::getNoticeId, NoticeAnalysis::getResult));
  }

  void send(Member member, NotificationSetting setting, List<Notice> arrived, Map<UUID, AnalysisResult> analyses, LocalDate today) {
    List<Interest> interests = setting.interestsOr(member.getInterests());
    List<String> keywords = setting.isOn(NotificationKind.KEYWORD)
        ? setting.getKeywords().stream().map(this::normalize).toList() : List.of();
    AcademicStanding standing = setting.isOn(NotificationKind.ELIGIBLE_ONLY) ? academicService.getStanding(member.getId()) : null;
    // 여러 게시판에 올라온 같은 글은 하나만 남긴다
    Map<NotificationDomain, List<Notice>> matched = arrived.stream()
        .filter(notice -> !ApplyPeriod.isClosed(notice.getApplyEnd(), notice.getApplyEndTime()))
        .filter(notice -> !noticeService.isOtherDepartment(notice.getSource(), member.getMajor()))
        .filter(notice -> domainOf(notice, setting, interests, keywords).isPresent())
        .filter(notice -> standing == null || isPossible(member, standing, analyses.get(notice.getId())))
        .collect(Collectors.toMap(notice -> normalize(notice.getTitle()), Function.identity(), (first, same) -> first))
        .values().stream()
        .sorted(Comparator.comparing(Notice::getApplyEnd, Comparator.nullsLast(Comparator.naturalOrder())).thenComparing(Notice::getTitle))
        .collect(Collectors.groupingBy(notice -> domainOf(notice, setting, interests, keywords).orElseThrow()));
    matched.forEach((domain, notices) -> send(member.getId(), domain, notices, interests, today));
  }

  // 켜 둔 분야의 글은 그 분야의 도메인으로, 키워드로만 찾은 글은 새 공지로 알린다
  private Optional<NotificationDomain> domainOf(Notice notice, NotificationSetting setting, List<Interest> interests, List<String> keywords) {
    NotificationDomain domain = NotificationKind.of(notice.getCategory()).getDomain();
    if (interests.contains(notice.getCategory()) && setting.isOn(domain)) {
      return Optional.of(domain);
    }
    return keywords.stream().anyMatch(normalize(notice.getTitle())::contains) ? Optional.of(NotificationDomain.NEW_NOTICE) : Optional.empty();
  }

  private void send(UUID memberId, NotificationDomain domain, List<Notice> matched, List<Interest> interests, LocalDate today) {
    String key = (domain == NotificationDomain.NEW_NOTICE ? "NEW_NOTICE:" : "NEW_NOTICE_" + domain + ":") + today;
    notificationSender.send(memberId, NotificationMessage.ofNotices(domain, key, title(matched, interests),
        urgent(matched, today) + summary(matched, interests), matched.stream().map(Notice::getId).toList()));
  }

  // 분석하지 않았거나 확실하지 않으면 놓치지 않게 알린다
  private boolean isPossible(Member member, AcademicStanding standing, AnalysisResult analysis) {
    return analysis == null || EligibilityJudge.judge(member, standing, analysis).verdict() != Verdict.NOT_ELIGIBLE;
  }

  private String title(List<Notice> notices, List<Interest> interests) {
    return notices.size() == 1 ? "%s 공지가 새로 올라왔어요".formatted(label(notices.getFirst(), interests))
        : "관심 있는 공지 %d개가 새로 올라왔어요".formatted(notices.size());
  }

  private String urgent(List<Notice> notices, LocalDate today) {
    long todayCount = notices.stream().filter(notice -> today.equals(notice.getApplyEnd())).count();
    long tomorrowCount = notices.stream().filter(notice -> today.plusDays(1).equals(notice.getApplyEnd())).count();
    if (todayCount > 0) {
      return notices.size() == 1 ? "오늘 마감돼요. " : "오늘 마감이 %d개 있어요. ".formatted(todayCount);
    }
    if (tomorrowCount > 0) {
      return notices.size() == 1 ? "내일 마감돼요. " : "내일 마감이 %d개 있어요. ".formatted(tomorrowCount);
    }
    return "";
  }

  // 예: 장학금 3개, 공모전·해커톤 2개
  private String summary(List<Notice> notices, List<Interest> interests) {
    if (notices.size() == 1) {
      return notices.getFirst().getTitle();
    }
    return notices.stream()
        .collect(Collectors.groupingBy(notice -> label(notice, interests), Collectors.counting()))
        .entrySet().stream()
        .sorted(Map.Entry.<String, Long>comparingByValue().reversed().thenComparing(Map.Entry.comparingByKey()))
        .map(entry -> "%s %d개".formatted(entry.getKey(), entry.getValue()))
        .collect(Collectors.joining(", "));
  }

  private String label(Notice notice, List<Interest> interests) {
    return interests.contains(notice.getCategory()) ? notice.getCategory().getLabel() : KEYWORD_LABEL;
  }

  private String normalize(String text) {
    return text.replaceAll("\\s", "").toLowerCase(Locale.ROOT);
  }
}
