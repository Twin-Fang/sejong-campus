package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import jakarta.persistence.criteria.AbstractQuery;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import jakarta.persistence.criteria.Subquery;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.jpa.domain.Specification;

/** 신청이 시작됐고 마감 전인 공지의 조건. 목록, 분야별 건수, 원문 확인이 같은 조건을 쓴다 */
public final class OpenNoticeSpecification {

  // 게시판마다 띄어쓰기와 뒤에 붙는 첨부 파일 이름이 달라 본문은 공백을 뺀 앞부분만 견준다
  private static final int OPENING_LENGTH = 200;

  private OpenNoticeSpecification() {
  }

  // 여러 게시판에 올라온 같은 공지는 하나만 남긴다. 목록에서 가장 앞에 오는, id가 가장 작은 글이다
  public static Specification<Notice> of(LocalDateTime now, LocalDate undatedSince, Set<String> excludedSources) {
    return (notice, query, builder) -> {
      Subquery<Integer> earlierCopy = query.subquery(Integer.class);
      Root<Notice> copy = earlierCopy.from(Notice.class);
      earlierCopy.select(builder.literal(1)).where(
          builder.equal(copy.get("title"), notice.get("title")),
          builder.equal(copy.get("publishedAt"), notice.get("publishedAt")),
          builder.or(
              builder.equal(copy.get("applyEnd"), notice.get("applyEnd")),
              builder.and(copy.get("applyEnd").isNull(), notice.get("applyEnd").isNull())),
          builder.lessThan(copy.<UUID>get("id"), notice.get("id")),
          builder.equal(opening(copy, builder), opening(notice, builder)),
          isListed(copy, earlierCopy, builder, now, undatedSince, excludedSources));
      return builder.and(
          isListed(notice, query, builder, now, undatedSince, excludedSources),
          builder.not(builder.exists(earlierCopy)));
    };
  }

  // 원문이 사라진 공지도 들어 있다. 워커가 원문이 다시 생겼는지 확인할 때 쓴다
  public static Specification<Notice> isOpen(LocalDateTime now, LocalDate undatedSince, Set<String> excludedSources) {
    return (notice, query, builder) -> isOpen(notice, query, builder, now, undatedSince, excludedSources);
  }

  private static Predicate isListed(Root<Notice> notice, AbstractQuery<?> query, CriteriaBuilder builder, LocalDateTime now,
      LocalDate undatedSince, Set<String> excludedSources) {
    return builder.and(
        isOpen(notice, query, builder, now, undatedSince, excludedSources),
        notice.get("sourceGoneAt").isNull());
  }

  private static Predicate isOpen(Root<Notice> notice, AbstractQuery<?> query, CriteriaBuilder builder, LocalDateTime now,
      LocalDate undatedSince, Set<String> excludedSources) {
    LocalDate today = now.toLocalDate();
    Expression<LocalDate> applyStart = notice.get("applyStart");
    Expression<LocalDate> applyEnd = notice.get("applyEnd");
    // 마감 시각을 모르면 그날이 끝날 때까지 받는다
    Predicate beforeDeadline = builder.or(
        builder.greaterThan(applyEnd, today),
        builder.and(builder.equal(applyEnd, today), builder.or(
            notice.get("applyEndTime").isNull(),
            builder.greaterThanOrEqualTo(notice.get("applyEndTime"), ApplyPeriod.minuteOf(now)))));
    // 마감일을 모르는 공지는 최근에 올라왔고 행사가 끝나지 않은 것만 넣는다
    Predicate undatedButCurrent = builder.and(
        applyEnd.isNull(),
        builder.greaterThanOrEqualTo(notice.get("publishedAt"), undatedSince),
        builder.not(isEventOver(notice, query, builder, today)));
    return builder.and(
        builder.or(applyStart.isNull(), builder.lessThanOrEqualTo(applyStart, today)),
        builder.or(beforeDeadline, undatedButCurrent),
        builder.or(notice.get("accepting").isNull(), builder.isTrue(notice.get("accepting"))),
        builder.not(notice.get("source").in(excludedSources)));
  }

  private static Expression<String> opening(Root<Notice> notice, CriteriaBuilder builder) {
    Expression<String> compact = builder.function("regexp_replace", String.class,
        notice.get("content"), builder.literal("\\s"), builder.literal(""), builder.literal("g"));
    return builder.substring(compact, 1, OPENING_LENGTH);
  }

  // 행사 날짜는 분석 결과 JSON 안에 yyyy-MM-dd로 시작하는 글자로 있어 글자끼리 견준다
  private static Predicate isEventOver(Root<Notice> notice, AbstractQuery<?> query, CriteriaBuilder builder, LocalDate today) {
    Subquery<Integer> subquery = query.subquery(Integer.class);
    Root<NoticeAnalysis> analysis = subquery.from(NoticeAnalysis.class);
    Expression<String> lastDay = builder.substring(
        builder.coalesce(eventValue(analysis, builder, "end"), eventValue(analysis, builder, "start")), 1, 10);
    return builder.exists(subquery.select(builder.literal(1)).where(
        builder.equal(analysis.get("noticeId"), notice.get("id")),
        builder.lessThan(lastDay, today.toString())));
  }

  private static Expression<String> eventValue(Root<NoticeAnalysis> analysis, CriteriaBuilder builder, String key) {
    return builder.function("jsonb_extract_path_text", String.class, analysis.get("result"), builder.literal("event"), builder.literal(key));
  }
}
