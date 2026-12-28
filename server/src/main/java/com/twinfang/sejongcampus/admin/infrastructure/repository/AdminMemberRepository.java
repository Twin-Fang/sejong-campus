package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActivityResponse.LoginFailure;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberCountsResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberNoticeResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberSummaryResponse;
import com.twinfang.sejongcampus.admin.core.MemberSeen;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 여러 기능의 표를 관리자 화면에 맞게 모아 읽는다
@Repository
@RequiredArgsConstructor
public class AdminMemberRepository {

  private static final String ANY_SUSPENDED = """
      EXISTS (SELECT 1 FROM suspension s WHERE s.student_id = m.student_id
        AND s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now()))""";
  private static final String SUSPENDED = ANY_SUSPENDED.replace("WHERE", "WHERE s.scope = '%s' AND");
  private static final String MATCHED = """
      FROM member m LEFT JOIN member_presence p ON p.member_id = m.id
      WHERE m.consented_at IS NOT NULL
        AND (strpos(m.student_id, :query) > 0 OR strpos(m.name, :query) > 0 OR strpos(coalesce(m.major, ''), :query) > 0)
        AND (NOT :suspendedOnly OR %s)
      """.formatted(ANY_SUSPENDED);
  private static final String DAYS_AGO = "m.consented_at >= ((now() AT TIME ZONE 'Asia/Seoul')::date - %d)::timestamp AT TIME ZONE 'Asia/Seoul'";
  private static final String ONLINE = "p.last_seen_at > now() - interval '5 minutes'";
  private static final String VISITED = "p.last_seen_at >= (now() AT TIME ZONE 'Asia/Seoul')::date::timestamp AT TIME ZONE 'Asia/Seoul'";

  private final JdbcClient jdbcClient;

  // strpos는 빈 검색어를 모두 맞는 것으로 본다. 접속으로 거르면 최근에 접속한 학생부터 준다
  public Page<AdminMemberSummaryResponse> search(String query, boolean suspendedOnly, MemberSeen seen, Pageable pageable) {
    String matched = MATCHED + switch (seen) {
      case null -> "";
      case ONLINE -> "AND " + ONLINE;
      case TODAY -> "AND " + VISITED;
    };
    List<AdminMemberSummaryResponse> found = jdbcClient.sql("""
            SELECT m.id, m.student_id, m.name, m.major, m.grade, m.enrollment_status, m.consented_at AS joined_at,
              (SELECT max(q.created_at) FROM question_history q WHERE q.member_id = m.id) AS last_question_at,
              p.last_seen_at,
              %s AS service_suspended, %s AS community_suspended, %s AS exam_suspended
            %s ORDER BY %s DESC, m.id LIMIT :size OFFSET :offset""".formatted(
            SUSPENDED.formatted("SERVICE"), SUSPENDED.formatted("COMMUNITY"), SUSPENDED.formatted("EXAM"), matched,
            seen == null ? "m.consented_at" : "p.last_seen_at"))
        .param("query", query)
        .param("suspendedOnly", suspendedOnly)
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminMemberSummaryResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + matched).param("query", query).param("suspendedOnly", suspendedOnly)
        .query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  // 날짜는 서울 기준이고, 최근 7일에는 오늘이 들어간다
  public AdminMemberCountsResponse count() {
    return jdbcClient.sql("""
            SELECT count(*) AS total, count(*) FILTER (WHERE %s) AS today, count(*) FILTER (WHERE %s) AS recent,
              count(*) FILTER (WHERE %s) AS suspended, count(*) FILTER (WHERE %s) AS online, count(*) FILTER (WHERE %s) AS visited
            FROM member m LEFT JOIN member_presence p ON p.member_id = m.id WHERE m.consented_at IS NOT NULL""".formatted(
            DAYS_AGO.formatted(0), DAYS_AGO.formatted(6), ANY_SUSPENDED, ONLINE, VISITED))
        .query(AdminMemberCountsResponse.class)
        .single();
  }

  public List<AdminMemberNoticeResponse> findSaves(UUID memberId) {
    return jdbcClient.sql("""
            SELECT n.id, n.title, n.url, s.saved_at AS at FROM saved_notice s JOIN notice n ON n.id = s.notice_id
            WHERE s.member_id = :memberId ORDER BY s.saved_at DESC""")
        .param("memberId", memberId)
        .query(AdminMemberNoticeResponse.class)
        .list();
  }

  public List<AdminMemberNoticeResponse> findViews(UUID memberId) {
    return jdbcClient.sql("""
            SELECT n.id, n.title, n.url, v.viewed_at AS at FROM notice_view v JOIN notice n ON n.id = v.notice_id
            WHERE v.member_id = :memberId ORDER BY v.viewed_at DESC""")
        .param("memberId", memberId)
        .query(AdminMemberNoticeResponse.class)
        .list();
  }

  public List<LoginFailure> findLoginFailures(LocalDate day) {
    return jdbcClient.sql("""
            SELECT student_id, address, failure_count FROM login_failure WHERE failed_on = :day
            ORDER BY failure_count DESC, student_id LIMIT 100""")
        .param("day", day)
        .query(LoginFailure.class)
        .list();
  }

  public List<Instant> findCrawlFinishedAt() {
    return jdbcClient.sql("SELECT finished_at FROM crawl_run ORDER BY id DESC LIMIT 20")
        .query(OffsetDateTime.class)
        .list().stream().map(OffsetDateTime::toInstant).toList();
  }
}
