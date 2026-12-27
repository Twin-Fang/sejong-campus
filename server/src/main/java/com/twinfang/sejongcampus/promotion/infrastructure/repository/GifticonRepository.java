package com.twinfang.sejongcampus.promotion.infrastructure.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 올려 둔 기프티콘. 번호는 암호화한 값만 오간다 */
@Repository
@RequiredArgsConstructor
public class GifticonRepository {

  private final JdbcClient jdbcClient;

  /** codeEncrypted가 비어 있으면 이미지다 */
  public record GifticonRow(UUID id, UUID prizeId, String codeEncrypted, String lastFour, Instant createdAt, Instant erasedAt) {
  }

  /** 관리자가 보는 기프티콘. given은 학생이 받았다는 뜻이다 */
  public record GifticonAdminRow(UUID id, UUID prizeId, String lastFour, Instant createdAt, boolean given) {
  }

  public UUID create(UUID prizeId) {
    return jdbcClient.sql("INSERT INTO promotion_gifticon (prize_id) VALUES (:prizeId) RETURNING id").param("prizeId", prizeId)
        .query(UUID.class).single();
  }

  public void setCode(UUID id, String encrypted, String lastFour) {
    jdbcClient.sql("UPDATE promotion_gifticon SET code_encrypted = :encrypted, last_four = :lastFour WHERE id = :id")
        .param("id", id).param("encrypted", encrypted).param("lastFour", lastFour)
        .update();
  }

  public Optional<GifticonRow> find(UUID id) {
    return jdbcClient.sql("SELECT * FROM promotion_gifticon WHERE id = :id").param("id", id).query(GifticonRow.class).optional();
  }

  /** 아직 아무도 받지 않은 것 하나. 이벤트를 잠근 뒤에 부른다 */
  public Optional<UUID> findFree(UUID prizeId) {
    return jdbcClient.sql("""
            SELECT g.id FROM promotion_gifticon g WHERE g.prize_id = :prizeId
              AND NOT EXISTS (SELECT 1 FROM promotion_winner w WHERE w.gifticon_id = g.id)
            ORDER BY g.created_at, g.id LIMIT 1""")
        .param("prizeId", prizeId)
        .query(UUID.class).optional();
  }

  public List<GifticonRow> findAll(UUID promotionId) {
    return jdbcClient.sql("SELECT g.* FROM promotion_gifticon g JOIN promotion_prize z ON z.id = g.prize_id WHERE z.promotion_id = :promotionId")
        .param("promotionId", promotionId)
        .query(GifticonRow.class).list();
  }

  public List<GifticonAdminRow> findForAdmin(UUID promotionId) {
    return jdbcClient.sql("""
            SELECT g.id, g.prize_id, g.last_four, g.created_at,
              EXISTS (SELECT 1 FROM promotion_winner w WHERE w.gifticon_id = g.id) AS given
            FROM promotion_gifticon g JOIN promotion_prize z ON z.id = g.prize_id
            WHERE z.promotion_id = :promotionId ORDER BY g.created_at DESC, g.id""")
        .param("promotionId", promotionId)
        .query(GifticonAdminRow.class).list();
  }

  /** 같은 이미지를 이 이벤트에 이미 올렸는지. 같은 기프티콘이 두 학생에게 가지 않게 한다 */
  public boolean hasSameImage(UUID promotionId, UUID gifticonId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM stored_file mine JOIN stored_file other ON other.sha256 = mine.sha256 AND other.id <> mine.id
              JOIN promotion_gifticon g ON g.id = other.target_id JOIN promotion_prize z ON z.id = g.prize_id
              WHERE mine.purpose = 'GIFTICON_IMAGE' AND other.purpose = 'GIFTICON_IMAGE' AND mine.target_id = :gifticonId
                AND other.deleted_at IS NULL AND z.promotion_id = :promotionId)""")
        .param("promotionId", promotionId).param("gifticonId", gifticonId)
        .query(Boolean.class).single();
  }

  /** 아무도 받지 않은 것만 지운다 */
  public boolean delete(UUID promotionId, UUID id) {
    return jdbcClient.sql("""
            DELETE FROM promotion_gifticon g USING promotion_prize z WHERE z.id = g.prize_id AND z.promotion_id = :promotionId AND g.id = :id
              AND NOT EXISTS (SELECT 1 FROM promotion_winner w WHERE w.gifticon_id = g.id)""")
        .param("promotionId", promotionId).param("id", id)
        .update() == 1;
  }

  /** 받는 기한과 쓸 수 있는 날이 모두 지난 지 오래된 기프티콘의 번호를 지우고 id를 준다 */
  public List<UUID> eraseOld(Instant before) {
    return jdbcClient.sql("""
            UPDATE promotion_gifticon g SET code_encrypted = NULL, last_four = NULL, erased_at = now()
            FROM promotion_prize z JOIN promotion p ON p.id = z.promotion_id
            WHERE z.id = g.prize_id AND g.erased_at IS NULL AND p.claim_by < :before
              AND (z.use_until IS NULL OR z.use_until < CAST(:before AS timestamptz)::date)
              AND NOT EXISTS (SELECT 1 FROM promotion_winner w WHERE w.gifticon_id = g.id AND w.claim_by >= :before)
            RETURNING g.id""")
        .param("before", Timestamp.from(before))
        .query(UUID.class).list();
  }
}
