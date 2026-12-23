package com.twinfang.sejongcampus.notice.application.service;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticePost;
import com.twinfang.sejongcampus.notice.application.dto.response.UpcomingNoticeResponse;
import com.twinfang.sejongcampus.notice.core.RecurringTitle;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.IntSummaryStatistics;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 해마다 비슷한 때에 올라온 공지를 찾아 곧 올라올 것을 알린다. 규칙과 맞힌 비율은 docs/experiments/recurring-notice.md에 있다
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class UpcomingNoticeService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 14일 안에 맞힌 비율이 기준(80%)을 넘는 것을 확인한 게시판만 쓴다
  private static final String SOURCE = "학사공지";
  private static final int EVIDENCE_YEARS = 3;
  private static final int MAX_SPREAD_DAYS = 14;
  private static final int WITHIN_DAYS = 60;
  private static final int LIMIT = 6;

  private final NoticeRepository noticeRepository;

  @Cacheable(cacheNames = "upcoming-notices", sync = true)
  public List<UpcomingNoticeResponse> getUpcomingNotices() {
    LocalDate today = LocalDate.now(SEOUL);
    return noticeRepository.findPostsBySource(SOURCE).stream()
        .filter(post -> RecurringTitle.isCall(post.title()) && !RecurringTitle.key(post.title()).isEmpty())
        .collect(Collectors.groupingBy(post -> RecurringTitle.key(post.title())))
        .values().stream()
        .flatMap(this::splitByHalf)
        .map(this::latestYears)
        .filter(posts -> isRegular(posts) && isSoon(posts.getFirst(), today))
        .sorted(Comparator.comparing(posts -> posts.getFirst().publishedAt()))
        .limit(LIMIT)
        .map(this::toResponse)
        .toList();
  }

  // 한 해에 두 번 이상 올라오는 공지는 상반기와 하반기를 다른 공지로 본다
  private Stream<List<NoticePost>> splitByHalf(List<NoticePost> posts) {
    long years = posts.stream().map(post -> post.publishedAt().getYear()).distinct().count();
    if (years == posts.size()) {
      return Stream.of(posts);
    }
    return posts.stream().collect(Collectors.partitioningBy(post -> post.publishedAt().getMonthValue() <= 6)).values().stream();
  }

  // 해마다 처음 올라온 글만 남겨 최근 것부터 준다
  private List<NoticePost> latestYears(List<NoticePost> posts) {
    Map<Integer, NoticePost> firstByYear = posts.stream().collect(Collectors.toMap(
        post -> post.publishedAt().getYear(), Function.identity(), (first, later) -> first,
        () -> new TreeMap<Integer, NoticePost>(Comparator.reverseOrder())));
    return firstByYear.values().stream().limit(EVIDENCE_YEARS).toList();
  }

  private boolean isRegular(List<NoticePost> posts) {
    if (posts.size() < EVIDENCE_YEARS || posts.get(0).publishedAt().getYear() - posts.get(1).publishedAt().getYear() != 1) {
      return false;
    }
    IntSummaryStatistics days = posts.stream().mapToInt(post -> post.publishedAt().getDayOfYear()).summaryStatistics();
    return days.getMax() - days.getMin() <= MAX_SPREAD_DAYS;
  }

  private boolean isSoon(NoticePost latest, LocalDate today) {
    LocalDate expected = latest.publishedAt().plusYears(1);
    return !expected.isBefore(today) && !expected.isAfter(today.plusDays(WITHIN_DAYS));
  }

  private UpcomingNoticeResponse toResponse(List<NoticePost> posts) {
    NoticePost latest = posts.getFirst();
    return new UpcomingNoticeResponse(latest.id(), RecurringTitle.name(latest.title()), SOURCE, latest.url(),
        posts.stream().map(NoticePost::publishedAt).toList());
  }
}
