package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActivityResponse.LoginFailure;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberNoticeResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberSummaryResponse;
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

  private static final String MATCHED = """
      FROM member m
      WHERE m.consented_at IS NOT NULL
        AND (strpos(m.student_id, :query) > 0 OR strpos(m.name, :query) > 0 OR strpos(coalesce(m.major, ''), :query) > 0)
      """;
  private static final String SUSPENDED = """
      EXISTS (SELECT 1 FROM suspension s WHERE s.student_id = m.student_id AND s.scope = '%s'
        AND s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now()))""";

  private final JdbcClient jdbcClient;

  // strpos는 빈 검색어를 모두 맞는 것으로 본다
  public Page<AdminMemberSummaryResponse> search(String query, Pageable pageable) {
    List<AdminMemberSummaryResponse> found = jdbcClient.sql("""
            SELECT m.id, m.student_id, m.name, m.major, m.grade, m.enrollment_status, m.consented_at AS joined_at,
              (SELECT max(q.created_at) FROM question_history q WHERE q.member_id = m.id) AS last_question_at,
              %s AS service_suspended, %s AS community_suspended
            %s ORDER BY m.consented_at DESC, m.id LIMIT :size OFFSET :offset""".formatted(
            SUSPENDED.formatted("SERVICE"), SUSPENDED.formatted("COMMUNITY"), MATCHED))
        .param("query", query)
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminMemberSummaryResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + MATCHED).param("query", query).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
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
