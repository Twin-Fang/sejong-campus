package com.twinfang.sejongcampus.review.application.service;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ApplyDate;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.review.application.dto.response.NoticeReviewResponse;
import com.twinfang.sejongcampus.review.application.dto.response.NoticeReviewResponse.ReviewNotice;
import com.twinfang.sejongcampus.review.application.dto.response.NoticeReviewResponse.Suggestion;
import com.twinfang.sejongcampus.review.core.ReviewStatus;
import com.twinfang.sejongcampus.review.core.ReviewType;
import com.twinfang.sejongcampus.review.infrastructure.repository.NoticeReviewRepository;
import com.twinfang.sejongcampus.review.infrastructure.repository.NoticeReviewRepository.ReadNotice;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 의심되는 공지를 찾는다. 관리자가 고친 값이 아니라 규칙과 AI가 읽은 값으로 비교하므로, 고친 뒤에도 처리하기 전까지 같은 건으로 남는다
@Component
@RequiredArgsConstructor
public class ReviewFinder {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int RECENT_DAYS = 30;

  private final NoticeReviewRepository noticeReviewRepository;

  // period는 관리자가 고치기 전에 정해진 신청 기간이다
  private record Candidate(Notice notice, AnalysisResult analysis, Instant readAt, ApplyPeriod period) {

    static Candidate from(ReadNotice row) {
      AnalysisResult analysis = row.analysis() == null ? null : row.analysis().getResult();
      Instant readAt = row.analysis() == null ? row.notice().getCreatedAt() : row.analysis().getUpdatedAt();
      return new Candidate(row.notice(), analysis, readAt, row.notice().resolvePeriod(analysis));
    }
  }

  public List<NoticeReviewResponse> findAll() {
    LocalDate today = LocalDate.now(SEOUL);
    LocalDate recentFrom = today.minusDays(RECENT_DAYS);
    List<Candidate> candidates = noticeReviewRepository.findCandidates(today, recentFrom, ExternalSources.NAMES).stream()
        .map(Candidate::from)
        .filter(candidate -> isCurrent(candidate, today, recentFrom))
        .toList();
    return Stream.concat(
            candidates.stream().filter(candidate -> candidate.analysis() != null).flatMap(this::findMisreadings),
            findScheduleConflicts(candidates))
        .sorted(Comparator.comparing(NoticeReviewResponse::createdAt).reversed().thenComparing(NoticeReviewResponse::id))
        .toList();
  }

  // 규칙과 AI 중 한쪽이라도 마감 전으로 읽었으면 확인할 공지다
  private boolean isCurrent(Candidate candidate, LocalDate today, LocalDate recentFrom) {
    LocalDate end = candidate.period().end();
    LocalDate ruleEnd = candidate.notice().getRuleApplyEnd();
    return (end != null && !end.isBefore(today))
        || (ruleEnd != null && !ruleEnd.isBefore(today))
        || (end == null && !candidate.notice().getPublishedAt().isBefore(recentFrom));
  }

  private Stream<NoticeReviewResponse> findMisreadings(Candidate candidate) {
    Notice notice = candidate.notice();
    AnalysisResult analysis = candidate.analysis();
    List<NoticeReviewResponse> reviews = new ArrayList<>();

    ApplyPeriod rule = notice.rulePeriod();
    ApplyPeriod ai = Boolean.FALSE.equals(analysis.accepting()) ? new ApplyPeriod(null, null) : ApplyPeriod.from(analysis);
    if (!rule.equals(ai)) {
      ApplyPeriod other = candidate.period().equals(rule) ? ai : rule;
      String evidence = Stream.of(analysis.applyEnd(), analysis.applyStart())
          .filter(Objects::nonNull).map(ApplyDate::evidence).findFirst().orElse(null);
      reviews.add(open(ReviewType.DATE, List.of(candidate), rule + "|" + ai,
          new Suggestion(notice.getCategory(), other.start(), other.end()), evidence));
    }

    Interest ruleCategory = notice.getRuleCategory();
    if (analysis.category() != null && analysis.category().code() != ruleCategory) {
      reviews.add(open(ReviewType.CATEGORY, List.of(candidate), ruleCategory + "|" + analysis.category().code(),
          new Suggestion(ruleCategory, notice.getApplyStart(), notice.getApplyEnd()), analysis.category().evidence()));
    }
    return reviews.stream();
  }

  private Stream<NoticeReviewResponse> findScheduleConflicts(List<Candidate> candidates) {
    return candidates.stream()
        .collect(Collectors.groupingBy(candidate -> candidate.notice().getTitle().strip()))
        .values().stream()
        .flatMap(sameTitle -> splitByGap(sameTitle).stream())
        .filter(group -> group.stream().map(candidate -> candidate.notice().getSource()).distinct().count() > 1)
        .filter(group -> group.stream().map(Candidate::period).distinct().count() > 1)
        .map(group -> open(ReviewType.SCHEDULE_CONFLICT, group,
            group.stream().map(candidate -> candidate.period().toString()).collect(Collectors.joining("|")), null, null));
  }

  // 해마다 같은 제목으로 올라오는 공지를 한 묶음으로 보지 않게, 30일 넘게 떨어진 곳에서 나눈다
  private List<List<Candidate>> splitByGap(List<Candidate> sortedByPublishedAt) {
    List<List<Candidate>> groups = new ArrayList<>();
    LocalDate previous = null;
    for (Candidate candidate : sortedByPublishedAt) {
      LocalDate publishedAt = candidate.notice().getPublishedAt();
      if (previous == null || publishedAt.isAfter(previous.plusDays(RECENT_DAYS))) {
        groups.add(new ArrayList<>());
      }
      groups.getLast().add(candidate);
      previous = publishedAt;
    }
    return groups;
  }

  private NoticeReviewResponse open(ReviewType type, List<Candidate> candidates, String comparedValues, Suggestion suggestion, String evidence) {
    String noticeIds = candidates.stream().map(candidate -> candidate.notice().getId().toString()).collect(Collectors.joining(","));
    UUID id = UUID.nameUUIDFromBytes((type + "|" + noticeIds + "|" + comparedValues).getBytes(StandardCharsets.UTF_8));
    Instant createdAt = candidates.stream().map(Candidate::readAt).max(Comparator.naturalOrder()).orElseThrow();
    return new NoticeReviewResponse(id, type, ReviewStatus.OPEN, candidates.stream().map(candidate -> ReviewNotice.from(candidate.notice())).toList(),
        suggestion, evidence, createdAt, null, null);
  }
}
