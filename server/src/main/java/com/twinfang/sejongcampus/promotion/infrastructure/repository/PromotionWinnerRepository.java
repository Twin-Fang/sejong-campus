package com.twinfang.sejongcampus.promotion.infrastructure.repository;

import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 뽑혔거나 선착순으로 받은 학생과 받을 곳. 쓰는 일은 이벤트를 잠근 뒤에 한다 */
@Repository
@RequiredArgsConstructor
public class PromotionWinnerRepository {

  private static final String SELECT = """
      SELECT w.*, z.name AS prize_name, z.delivery, z.use_place, z.use_until
      FROM promotion_winner w JOIN promotion_prize z ON z.id = w.prize_id\s""";

  private final JdbcClient jdbcClient;

  public record WinnerRow(UUID id, UUID promotionId, UUID prizeId, UUID memberId, int number, UUID gifticonId, Instant claimBy,
      Instant wonAt, Instant claimedAt, Instant usedAt, Instant sentAt, Instant canceledAt, String prizeName, PrizeDelivery delivery,
      String usePlace, LocalDate useUntil) {
  }

  /** 관리자가 보는 받은 학생. 탈퇴했거나 오래되면 학번과 이름이 비어 있다 */
  public record WinnerPersonRow(UUID id, int number, UUID prizeId, String prizeName, PrizeDelivery delivery, String studentId, String name,
      Instant claimBy, Instant wonAt, Instant claimedAt, Instant usedAt, Instant sentAt, Instant canceledAt, Boolean image, String lastFour,
      boolean receiver) {
  }

  /** 모두에게 보일 이름을 만들 때만 읽는다. 그대로 응답에 넣지 않는다 */
  public record NameRow(UUID prizeId, UUID memberId, String studentId, String major, String name) {
  }

  public record NumberRow(UUID memberId, int number) {
  }

  /** 탈퇴하거나 정지된 학생이면 넣지 않고 false다 */
  public boolean create(UUID promotionId, UUID prizeId, UUID memberId, int number, UUID gifticonId, Instant claimBy, Instant wonAt) {
    return jdbcClient.sql("""
            INSERT INTO promotion_winner (promotion_id, prize_id, member_id, number, gifticon_id, claim_by, won_at, claimed_at)
            SELECT :promotionId, :prizeId, m.id, :number, CAST(:gifticonId AS uuid), :claimBy, :wonAt,
              CASE WHEN CAST(:gifticonId AS uuid) IS NOT NULL THEN CAST(:wonAt AS timestamptz) END
            FROM member m WHERE m.id = :memberId AND NOT EXISTS (SELECT 1 FROM suspension s WHERE s.student_id = m.student_id
              AND s.scope = 'SERVICE' AND s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now()))""")
        .param("promotionId", promotionId).param("prizeId", prizeId).param("memberId", memberId).param("number", number)
        .param("gifticonId", gifticonId == null ? null : gifticonId.toString())
        .param("claimBy", Timestamp.from(claimBy)).param("wonAt", Timestamp.from(wonAt))
        .update() == 1;
  }

  public Optional<WinnerRow> findMine(UUID promotionId, UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE w.promotion_id = :promotionId AND w.member_id = :memberId")
        .param("promotionId", promotionId).param("memberId", memberId)
        .query(WinnerRow.class).optional();
  }

  public Map<UUID, WinnerRow> findMine(UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE w.member_id = :memberId").param("memberId", memberId)
        .query(WinnerRow.class).list().stream().collect(Collectors.toMap(WinnerRow::promotionId, Function.identity()));
  }

  public Optional<WinnerRow> find(UUID promotionId, UUID id) {
    return jdbcClient.sql(SELECT + "WHERE w.id = :id AND w.promotion_id = :promotionId").param("id", id).param("promotionId", promotionId)
        .query(WinnerRow.class).optional();
  }

  public List<NumberRow> findNumbers(UUID promotionId) {
    return jdbcClient.sql("SELECT member_id, number FROM promotion_winner WHERE promotion_id = :promotionId ORDER BY number")
        .param("promotionId", promotionId)
        .query(NumberRow.class).list();
  }

  public List<NameRow> findNames(UUID promotionId) {
    return jdbcClient.sql("""
            SELECT w.prize_id, m.id AS member_id, m.student_id, m.major, m.name FROM promotion_winner w JOIN member m ON m.id = w.member_id
            WHERE w.promotion_id = :promotionId AND w.canceled_at IS NULL ORDER BY w.number""")
        .param("promotionId", promotionId)
        .query(NameRow.class).list();
  }

  public List<WinnerPersonRow> findPeople(UUID promotionId) {
    return jdbcClient.sql("""
            SELECT w.*, z.name AS prize_name, z.delivery, m.student_id, m.name, g.last_four,
              CASE WHEN g.id IS NOT NULL THEN g.last_four IS NULL END AS image, r.winner_id IS NOT NULL AS receiver
            FROM promotion_winner w JOIN promotion_prize z ON z.id = w.prize_id LEFT JOIN member m ON m.id = w.member_id
            LEFT JOIN promotion_gifticon g ON g.id = w.gifticon_id LEFT JOIN promotion_receiver r ON r.winner_id = w.id
            WHERE w.promotion_id = :promotionId ORDER BY z.sort_order, w.number""")
        .param("promotionId", promotionId)
        .query(WinnerPersonRow.class).list();
  }

  /** 받은 기프티콘을 적는다. 실물이면 gifticonId가 null이다 */
  public void claim(UUID id, UUID gifticonId) {
    jdbcClient.sql("UPDATE promotion_winner SET claimed_at = COALESCE(claimed_at, now()), gifticon_id = CAST(:gifticonId AS uuid) WHERE id = :id")
        .param("id", id).param("gifticonId", gifticonId == null ? null : gifticonId.toString())
        .update();
  }

  public void setUsed(UUID id, boolean used) {
    jdbcClient.sql("UPDATE promotion_winner SET used_at = CASE WHEN :used THEN now() END WHERE id = :id").param("id", id).param("used", used)
        .update();
  }

  public void cancel(UUID id) {
    jdbcClient.sql("UPDATE promotion_winner SET canceled_at = now() WHERE id = :id").param("id", id).update();
  }

  public void markSent(UUID id) {
    jdbcClient.sql("UPDATE promotion_winner SET sent_at = now() WHERE id = :id").param("id", id).update();
    jdbcClient.sql("DELETE FROM promotion_receiver WHERE winner_id = :id").param("id", id).update();
  }

  /** 받는 기한을 바꾸면 아직 받지 않은 학생에게도 적용한다. 따로 정해 준 기한은 그대로 둔다 */
  public void changeClaimBy(UUID promotionId, Instant from, Instant to) {
    jdbcClient.sql("""
            UPDATE promotion_winner SET claim_by = :to WHERE promotion_id = :promotionId AND claim_by = :from AND claimed_at IS NULL""")
        .param("promotionId", promotionId).param("from", Timestamp.from(from)).param("to", Timestamp.from(to))
        .update();
  }

  public void saveReceiver(UUID winnerId, UUID memberId, String encrypted) {
    jdbcClient.sql("""
            INSERT INTO promotion_receiver (winner_id, member_id, encrypted) VALUES (:winnerId, :memberId, :encrypted)
            ON CONFLICT (winner_id) DO UPDATE SET encrypted = EXCLUDED.encrypted""")
        .param("winnerId", winnerId).param("memberId", memberId).param("encrypted", encrypted)
        .update();
  }

  public Optional<String> findReceiver(UUID winnerId) {
    return jdbcClient.sql("SELECT encrypted FROM promotion_receiver WHERE winner_id = :winnerId").param("winnerId", winnerId)
        .query(String.class).optional();
  }

  /** 받는 기한이 지난 지 오래됐는데 보내지 않은 받을 곳을 지운다 */
  public void deleteOldReceivers(Instant claimedBefore) {
    jdbcClient.sql("DELETE FROM promotion_receiver r USING promotion_winner w WHERE w.id = r.winner_id AND w.claim_by < :claimedBefore")
        .param("claimedBefore", Timestamp.from(claimedBefore))
        .update();
  }

  /** 오래된 이벤트에서 누가 받았는지를 지운다. 기프티콘은 쓸 수 있는 날이 지난 지도 오래돼야 지운다 */
  public void eraseOld(Instant claimedBefore, Instant usableBefore) {
    jdbcClient.sql("""
            UPDATE promotion_winner w SET member_id = NULL FROM promotion_prize z
            WHERE z.id = w.prize_id AND w.member_id IS NOT NULL AND w.claim_by < :claimedBefore
              AND (z.use_until IS NULL OR w.gifticon_id IS NULL OR z.use_until < CAST(:usableBefore AS timestamptz)::date)""")
        .param("claimedBefore", Timestamp.from(claimedBefore)).param("usableBefore", Timestamp.from(usableBefore))
        .update();
  }
}
