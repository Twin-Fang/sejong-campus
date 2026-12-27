package com.twinfang.sejongcampus.promotion.infrastructure.repository;

import com.twinfang.sejongcampus.promotion.core.PromotionCondition;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 추첨의 응모와 참여 조건 */
@Repository
@RequiredArgsConstructor
public class PromotionEntryRepository {

  private static final String CAN_WIN = """
      NOT EXISTS (SELECT 1 FROM promotion_winner w WHERE w.promotion_id = e.promotion_id AND w.member_id = e.member_id)
      AND NOT EXISTS (SELECT 1 FROM suspension s JOIN member m ON m.student_id = s.student_id
        WHERE m.id = e.member_id AND s.scope = 'SERVICE' AND s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now()))""";

  private final JdbcClient jdbcClient;

  public record EntryRow(UUID promotionId, Instant appliedAt) {
  }

  public record ApplicantRow(String studentId, String name, Instant appliedAt) {
  }

  public record CountRow(UUID promotionId, int count) {
  }

  /** 이미 응모했으면 그대로 둔다 */
  public void create(UUID promotionId, UUID memberId) {
    jdbcClient.sql("INSERT INTO promotion_entry (promotion_id, member_id) VALUES (:promotionId, :memberId) ON CONFLICT DO NOTHING")
        .param("promotionId", promotionId).param("memberId", memberId)
        .update();
  }

  public void delete(UUID promotionId, UUID memberId) {
    jdbcClient.sql("DELETE FROM promotion_entry WHERE promotion_id = :promotionId AND member_id = :memberId")
        .param("promotionId", promotionId).param("memberId", memberId)
        .update();
  }

  public Map<UUID, Instant> findMine(UUID memberId) {
    return jdbcClient.sql("SELECT promotion_id, applied_at FROM promotion_entry WHERE member_id = :memberId").param("memberId", memberId)
        .query(EntryRow.class).list().stream().collect(Collectors.toMap(EntryRow::promotionId, EntryRow::appliedAt));
  }

  /** 아직 뽑히지 않았고 정지되지 않은 응모자를 응모한 순서로 준다 */
  public List<UUID> findCandidates(UUID promotionId) {
    return jdbcClient.sql("SELECT e.member_id FROM promotion_entry e WHERE e.promotion_id = :promotionId AND " + CAN_WIN
            + " ORDER BY e.applied_at, e.member_id")
        .param("promotionId", promotionId)
        .query(UUID.class).list();
  }

  public Map<UUID, Integer> count() {
    return jdbcClient.sql("SELECT promotion_id, count(*) AS count FROM promotion_entry GROUP BY promotion_id")
        .query(CountRow.class).list().stream().collect(Collectors.toMap(CountRow::promotionId, CountRow::count));
  }

  public Page<ApplicantRow> findApplicants(UUID promotionId, Pageable pageable) {
    List<ApplicantRow> found = jdbcClient.sql("""
            SELECT m.student_id, m.name, e.applied_at FROM promotion_entry e JOIN member m ON m.id = e.member_id
            WHERE e.promotion_id = :promotionId ORDER BY e.applied_at, m.student_id LIMIT :size OFFSET :offset""")
        .param("promotionId", promotionId).param("size", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query(ApplicantRow.class).list();
    long total = jdbcClient.sql("SELECT count(*) FROM promotion_entry WHERE promotion_id = :promotionId").param("promotionId", promotionId)
        .query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public boolean isMet(PromotionCondition condition, UUID memberId, Instant since) {
    String query = switch (condition) {
      case NONE -> null;
      case SAVE_NOTICE -> "SELECT 1 FROM saved_notice WHERE member_id = :memberId AND saved_at >= :since";
      // 장터 글은 공간이 없는 게시판에, 연구실 글은 lab_post에 있다
      case WRITE_POST -> """
          SELECT 1 FROM community_post p JOIN community_board b ON b.id = p.board_id
          WHERE p.member_id = :memberId AND p.created_at >= :since AND p.deleted_at IS NULL AND b.space IS NOT NULL
            AND NOT EXISTS (SELECT 1 FROM lab_post l WHERE l.post_id = p.id)""";
      case MAKE_MEET -> """
          SELECT 1 FROM meet t WHERE t.created_at >= :since AND t.confirmed_date IS NOT NULL AND EXISTS (
            SELECT 1 FROM meet_participant n WHERE n.meet_id = t.id AND n.member_id = :memberId AND n.left_at IS NULL)""";
    };
    return query == null || jdbcClient.sql("SELECT EXISTS (" + query + ")")
        .param("memberId", memberId).param("since", Timestamp.from(since))
        .query(Boolean.class).single();
  }

  /** 받는 기한이 지난 지 오래된 이벤트의 응모 기록을 지운다 */
  public void deleteOld(Instant claimedBefore) {
    jdbcClient.sql("DELETE FROM promotion_entry e USING promotion p WHERE p.id = e.promotion_id AND p.claim_by < :claimedBefore")
        .param("claimedBefore", Timestamp.from(claimedBefore))
        .update();
  }
}
