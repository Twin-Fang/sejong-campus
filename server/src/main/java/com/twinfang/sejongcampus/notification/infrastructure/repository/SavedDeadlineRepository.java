package com.twinfang.sejongcampus.notification.infrastructure.repository;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class SavedDeadlineRepository {

  private final JdbcClient jdbcClient;

  // knownApplyEnd는 저장했거나 마지막으로 알린 때의 마감일이다. 그때 마감일이 없었으면 null이다
  public record SavedDeadline(UUID memberId, UUID noticeId, String title, LocalDate applyEnd, LocalDate knownApplyEnd) {
  }

  public List<SavedDeadline> findClosingOn(List<LocalDate> days) {
    return jdbcClient.sql("""
            SELECT s.member_id, n.id AS notice_id, n.title, n.apply_end, s.known_apply_end
            FROM saved_notice s JOIN notice n ON n.id = s.notice_id
            WHERE n.apply_end IN (:days) AND n.source_gone_at IS NULL
            ORDER BY n.apply_end, n.title""")
        .param("days", days)
        .query(SavedDeadline.class)
        .list();
  }

  // 본문이 바뀐 공지는 다시 분석할 때까지 마감일이 잠시 틀릴 수 있어, 지금 본문을 분석했거나 관리자가 고친 것만 본다
  public List<SavedDeadline> findChanged(LocalDate today) {
    return jdbcClient.sql("""
            SELECT s.member_id, n.id AS notice_id, n.title, n.apply_end, s.known_apply_end
            FROM saved_notice s JOIN notice n ON n.id = s.notice_id
            WHERE n.apply_end >= :today AND n.apply_end IS DISTINCT FROM s.known_apply_end AND n.source_gone_at IS NULL
              AND (n.corrected_at IS NOT NULL OR EXISTS (SELECT 1 FROM notice_analysis a
                WHERE a.notice_id = n.id AND upper(a.content_hash) = upper(md5(n.title || '|' || n.content))))
            ORDER BY n.apply_end, n.title""")
        .param("today", today)
        .query(SavedDeadline.class)
        .list();
  }

  public void markKnown(SavedDeadline deadline) {
    jdbcClient.sql("""
            UPDATE saved_notice SET known_apply_end = :applyEnd WHERE member_id = :memberId AND notice_id = :noticeId""")
        .param("applyEnd", deadline.applyEnd())
        .param("memberId", deadline.memberId())
        .param("noticeId", deadline.noticeId())
        .update();
  }
}
