package com.twinfang.sejongcampus.promotion.infrastructure.repository;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.promotion.core.Prize;
import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionCondition;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 경품 이벤트와 경품, 여는 알림, 뽑은 기록 */
@Repository
@RequiredArgsConstructor
public class PromotionRepository {

  private static final String SELECT = """
      SELECT p.*, (SELECT COALESCE(sum(CASE WHEN p.kind = 'FIRST_COME' AND z.delivery = 'GIFTICON'
          THEN least(z.quantity, (SELECT count(*) FROM promotion_gifticon g WHERE g.prize_id = z.id)) ELSE z.quantity END), 0)
        FROM promotion_prize z WHERE z.promotion_id = p.id) AS stock
      FROM promotion p\s""";

  private final JdbcClient jdbcClient;

  /** 올리거나 고칠 값 */
  public record PromotionValues(PromotionKind kind, String title, String description, PromotionCondition condition, Instant startsAt,
      Instant endsAt, Instant announceAt, Instant claimBy) {
  }

  /** reason이 있으면 다시 뽑은 것이다 */
  public record DrawRow(String prizeName, int winnerCount, int candidateCount, String reason, String adminName, Instant drawnAt) {
  }

  public Optional<Promotion> find(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE p.id = :id").param("id", id).query(this::toPromotion).optional();
  }

  /** 당첨과 기프티콘을 정하는 일이 겹치지 않게 한다. 서버가 둘이어도 차례로 한다 */
  public Promotion lock(UUID id) {
    jdbcClient.sql("SELECT id FROM promotion WHERE id = :id FOR NO KEY UPDATE").param("id", id).query(UUID.class).optional();
    return find(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  /** 응모하는 동안 뽑거나 고치지 못하게 한다. 응모끼리는 함께 할 수 있다 */
  public Promotion lockShared(UUID id) {
    jdbcClient.sql("SELECT id FROM promotion WHERE id = :id FOR SHARE").param("id", id).query(UUID.class).optional();
    return find(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  public List<Promotion> findEndingAfter(Instant since) {
    return jdbcClient.sql(SELECT + "WHERE p.ends_at > :since ORDER BY p.ends_at, p.id").param("since", Timestamp.from(since))
        .query(this::toPromotion).list();
  }

  public List<Promotion> findAll() {
    return jdbcClient.sql(SELECT + "ORDER BY p.starts_at DESC, p.id").query(this::toPromotion).list();
  }

  /** 발표할 때가 됐고 아직 뽑지 않은 추첨 */
  public List<UUID> findDrawable() {
    return jdbcClient.sql("SELECT id FROM promotion WHERE kind = 'RAFFLE' AND drawn_at IS NULL AND stopped_at IS NULL AND announce_at <= now()")
        .query(UUID.class).list();
  }

  public UUID create(PromotionValues values, String createdBy) {
    return bind(jdbcClient.sql("""
            INSERT INTO promotion (kind, title, description, condition, starts_at, ends_at, announce_at, claim_by, created_by)
            VALUES (:kind, :title, :description, :condition, :startsAt, :endsAt, :announceAt, :claimBy, :createdBy) RETURNING id"""), values)
        .param("kind", values.kind().name())
        .param("createdBy", createdBy)
        .query(UUID.class).single();
  }

  public void update(UUID id, PromotionValues values) {
    bind(jdbcClient.sql("""
            UPDATE promotion SET title = :title, description = :description, condition = :condition, starts_at = :startsAt,
              ends_at = :endsAt, announce_at = :announceAt, claim_by = :claimBy
            WHERE id = :id"""), values)
        .param("id", id)
        .update();
  }

  public void setStopped(UUID id, boolean stopped) {
    jdbcClient.sql("UPDATE promotion SET stopped_at = CASE WHEN :stopped THEN now() END WHERE id = :id")
        .param("id", id).param("stopped", stopped)
        .update();
  }

  public void markDrawn(UUID id, int applicantCount) {
    jdbcClient.sql("UPDATE promotion SET drawn_at = now(), applicant_count = :applicantCount WHERE id = :id")
        .param("id", id).param("applicantCount", applicantCount)
        .update();
  }

  public void markSoldOut(UUID id, Instant soldOutAt) {
    jdbcClient.sql("UPDATE promotion SET sold_out_at = COALESCE(sold_out_at, :soldOutAt) WHERE id = :id")
        .param("id", id).param("soldOutAt", Timestamp.from(soldOutAt))
        .update();
  }

  public void raiseApplicantCount(UUID id, int number) {
    jdbcClient.sql("UPDATE promotion SET applicant_count = :number WHERE id = :id AND applicant_count < :number")
        .param("id", id).param("number", number)
        .update();
  }

  public List<Prize> findPrizes(Collection<UUID> promotionIds) {
    return jdbcClient.sql("""
            SELECT z.*, (SELECT count(*) FROM promotion_gifticon g WHERE g.prize_id = z.id) AS uploaded
            FROM promotion_prize z WHERE z.promotion_id = ANY(CAST(:ids AS uuid[])) ORDER BY z.promotion_id, z.sort_order""")
        .param("ids", promotionIds.stream().map(UUID::toString).toArray(String[]::new))
        .query((rs, row) -> new Prize(rs.getObject("id", UUID.class), rs.getObject("promotion_id", UUID.class), rs.getString("name"),
            rs.getInt("quantity"), rs.getInt("price"), PrizeDelivery.valueOf(rs.getString("delivery")), rs.getString("use_place"),
            rs.getObject("use_until", LocalDate.class), rs.getInt("uploaded")))
        .list();
  }

  public void createPrize(Prize prize, int order) {
    bind(jdbcClient.sql("""
            INSERT INTO promotion_prize (promotion_id, sort_order, name, quantity, price, delivery, use_place, use_until)
            VALUES (:promotionId, :order, :name, :quantity, :price, :delivery, :usePlace, :useUntil)"""), prize, order)
        .param("promotionId", prize.promotionId()).param("delivery", prize.delivery().name())
        .update();
  }

  public void updatePrize(Prize prize, int order) {
    bind(jdbcClient.sql("""
            UPDATE promotion_prize SET sort_order = :order, name = :name, quantity = :quantity, price = :price, use_place = :usePlace,
              use_until = :useUntil
            WHERE id = :id"""), prize, order)
        .param("id", prize.id())
        .update();
  }

  public void deletePrize(UUID id) {
    jdbcClient.sql("DELETE FROM promotion_prize WHERE id = :id").param("id", id).update();
  }

  public void addDraw(UUID promotionId, String prizeName, int winnerCount, int candidateCount, String reason, String adminName) {
    jdbcClient.sql("""
            INSERT INTO promotion_draw (promotion_id, prize_name, winner_count, candidate_count, reason, admin_name)
            VALUES (:promotionId, :prizeName, :winnerCount, :candidateCount, :reason, :adminName)""")
        .param("promotionId", promotionId).param("prizeName", prizeName, Types.VARCHAR)
        .param("winnerCount", winnerCount).param("candidateCount", candidateCount)
        .param("reason", reason, Types.VARCHAR).param("adminName", adminName, Types.VARCHAR)
        .update();
  }

  public List<DrawRow> findDraws(UUID promotionId) {
    return jdbcClient.sql("SELECT * FROM promotion_draw WHERE promotion_id = :id ORDER BY id DESC").param("id", promotionId)
        .query(DrawRow.class).list();
  }

  public void addAlarm(UUID eventId, UUID memberId) {
    jdbcClient.sql("INSERT INTO promotion_alarm (event_id, member_id) VALUES (:eventId, :memberId) ON CONFLICT DO NOTHING")
        .param("eventId", eventId).param("memberId", memberId)
        .update();
  }

  public void removeAlarm(UUID eventId, UUID memberId) {
    jdbcClient.sql("DELETE FROM promotion_alarm WHERE event_id = :eventId AND member_id = :memberId")
        .param("eventId", eventId).param("memberId", memberId)
        .update();
  }

  public Set<UUID> findAlarms(UUID memberId) {
    return Set.copyOf(jdbcClient.sql("SELECT event_id FROM promotion_alarm WHERE member_id = :memberId").param("memberId", memberId)
        .query(UUID.class).list());
  }

  public record AlarmCountRow(UUID eventId, int count) {
  }

  public Map<UUID, Integer> countAlarms() {
    return jdbcClient.sql("SELECT event_id, count(*) AS count FROM promotion_alarm GROUP BY event_id").query(AlarmCountRow.class).list().stream()
        .collect(Collectors.toMap(AlarmCountRow::eventId, AlarmCountRow::count));
  }

  /** 알림을 신청한 이벤트 가운데 before 전에 열리는 것 */
  public List<OpeningRow> findOpening(Instant before) {
    return jdbcClient.sql("""
            SELECT e.id, e.title, e.starts_at FROM (
              SELECT id, title, starts_at FROM promotion WHERE stopped_at IS NULL
              UNION ALL SELECT id, title, starts_at FROM mission_event WHERE enabled) e
            WHERE e.starts_at <= :before AND EXISTS (SELECT 1 FROM promotion_alarm a WHERE a.event_id = e.id)""")
        .param("before", Timestamp.from(before))
        .query(OpeningRow.class).list();
  }

  public record OpeningRow(UUID id, String title, Instant startsAt) {
  }

  /** 알림을 신청한 학생을 꺼내면서 지운다. 서버가 둘이어도 한 학생은 한 번만 나온다 */
  public List<UUID> takeAlarms(UUID eventId) {
    return jdbcClient.sql("DELETE FROM promotion_alarm WHERE event_id = :eventId RETURNING member_id").param("eventId", eventId)
        .query(UUID.class).list();
  }

  private JdbcClient.StatementSpec bind(JdbcClient.StatementSpec statement, PromotionValues values) {
    return statement
        .param("title", values.title()).param("description", values.description()).param("condition", values.condition().name())
        .param("startsAt", Timestamp.from(values.startsAt())).param("endsAt", Timestamp.from(values.endsAt()))
        .param("announceAt", values.announceAt() == null ? null : Timestamp.from(values.announceAt()), Types.TIMESTAMP)
        .param("claimBy", Timestamp.from(values.claimBy()));
  }

  private JdbcClient.StatementSpec bind(JdbcClient.StatementSpec statement, Prize prize, int order) {
    return statement
        .param("order", order).param("name", prize.name()).param("quantity", prize.quantity()).param("price", prize.price())
        .param("usePlace", prize.usePlace(), Types.VARCHAR).param("useUntil", prize.useUntil(), Types.DATE);
  }

  private Promotion toPromotion(ResultSet row, int index) throws SQLException {
    return new Promotion(row.getObject("id", UUID.class), PromotionKind.valueOf(row.getString("kind")), row.getString("title"),
        row.getString("description"), PromotionCondition.valueOf(row.getString("condition")), instant(row, "starts_at"),
        instant(row, "ends_at"), instant(row, "announce_at"), instant(row, "claim_by"), instant(row, "stopped_at"),
        instant(row, "drawn_at"), instant(row, "sold_out_at"), row.getInt("applicant_count"), instant(row, "created_at"), row.getInt("stock"));
  }

  private Instant instant(ResultSet row, String column) throws SQLException {
    Timestamp value = row.getTimestamp(column);
    return value == null ? null : value.toInstant();
  }
}
