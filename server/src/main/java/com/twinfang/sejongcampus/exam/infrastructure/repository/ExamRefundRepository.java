package com.twinfang.sejongcampus.exam.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import com.twinfang.sejongcampus.exam.core.ExamRefundReason;
import com.twinfang.sejongcampus.exam.core.ExamRefundStatus;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 산 학생이 낸 환불 요청 */
@Repository
@RequiredArgsConstructor
public class ExamRefundRepository {

  private static final String REQUEST_STATUS =
      "CASE WHEN r.handled_at IS NULL THEN 'REQUESTED' WHEN r.approved THEN 'APPROVED' ELSE 'REJECTED' END";
  // 자료 e에 :memberId가 가장 최근에 낸 요청의 상태. 요청하지 않았으면 null이다
  static final String STATUS = """
      (SELECT %s FROM exam_refund_request r JOIN exam_purchase p ON p.id = r.purchase_id
       WHERE p.material_id = e.id AND p.buyer_id = :memberId ORDER BY r.created_at DESC LIMIT 1)""".formatted(REQUEST_STATUS);

  private final JdbcClient jdbcClient;

  // status는 환불을 요청하지 않았으면 null이다
  public record LatestPurchase(UUID id, Instant createdAt, Instant refundedAt, ExamRefundStatus status) {
  }

  public record Handled(UUID purchaseId, UUID buyerId, ExamRefundReason reason) {
  }

  // detail은 직접 적은 이유다. 크레딧은 구매 당시에 낸 양과 판매자가 받은 양이다
  public record RefundRequest(UUID id, UUID materialId, ExamRefundReason reason, String detail, Instant createdAt, Instant handledAt,
      String handledBy, Boolean approved, Instant purchasedAt, int price, int sellerAmount, Reporter buyer) {
  }

  public Optional<LatestPurchase> findLatestPurchase(UUID materialId, UUID memberId) {
    return jdbcClient.sql("SELECT p.id, p.created_at, p.refunded_at, CASE WHEN r.id IS NOT NULL THEN " + REQUEST_STATUS + """
             END AS status FROM exam_purchase p LEFT JOIN exam_refund_request r ON r.purchase_id = p.id
            WHERE p.material_id = :materialId AND p.buyer_id = :memberId ORDER BY p.created_at DESC LIMIT 1""")
        .param("materialId", materialId)
        .param("memberId", memberId)
        .query(LatestPurchase.class)
        .optional();
  }

  public void create(UUID purchaseId, ExamRefundReason reason, String detail) {
    jdbcClient.sql("INSERT INTO exam_refund_request (purchase_id, reason, detail) VALUES (:purchaseId, :reason, :detail)")
        .param("purchaseId", purchaseId)
        .param("reason", reason.name())
        .param("detail", detail)
        .update();
  }

  public Optional<UUID> findMaterialId(UUID id) {
    return jdbcClient.sql("SELECT p.material_id FROM exam_refund_request r JOIN exam_purchase p ON p.id = r.purchase_id WHERE r.id = :id")
        .param("id", id)
        .query(UUID.class)
        .optional();
  }

  /** 이미 처리한 요청이면 비어 있다 */
  public Optional<Handled> handle(UUID id, boolean approved, String admin) {
    return jdbcClient.sql("""
            UPDATE exam_refund_request r SET handled_at = now(), handled_by = :admin, approved = :approved
            FROM exam_purchase p WHERE p.id = r.purchase_id AND r.id = :id AND r.handled_at IS NULL
            RETURNING r.purchase_id, p.buyer_id, r.reason""")
        .param("id", id)
        .param("approved", approved)
        .param("admin", admin)
        .query(Handled.class)
        .optional();
  }

  /** 삭제를 확정하며 환불한 구매의 요청을 승인한 것으로 바꾼다. 산 학생마다 요청의 id를 준다 */
  public Map<UUID, UUID> approveRefunded(UUID materialId, String admin) {
    return jdbcClient.sql("""
            UPDATE exam_refund_request r SET handled_at = now(), handled_by = :admin, approved = true
            FROM exam_purchase p WHERE p.id = r.purchase_id AND p.material_id = :materialId AND p.refunded_at IS NOT NULL AND r.handled_at IS NULL
            RETURNING p.buyer_id, r.id""")
        .param("materialId", materialId)
        .param("admin", admin)
        .query((rs, row) -> Map.entry(rs.getObject(1, UUID.class), rs.getObject(2, UUID.class)))
        .list().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  public Page<RefundRequest> find(boolean handled, Pageable pageable) {
    String where = " FROM exam_refund_request r WHERE r.handled_at IS " + (handled ? "NOT NULL" : "NULL");
    List<RefundRequest> found = jdbcClient.sql("""
            SELECT r.*, p.material_id, p.created_at AS purchased_at, p.paid_amount + p.earned_amount AS price, p.seller_amount,
              m.id AS member_id, m.student_id, m.name
            FROM (SELECT r.*""" + where + " ORDER BY " + (handled ? "r.handled_at DESC" : "r.created_at") + """
            , r.id LIMIT :limit OFFSET :offset) r
            JOIN exam_purchase p ON p.id = r.purchase_id
            JOIN member m ON m.id = p.buyer_id
            ORDER BY\s""" + (handled ? "r.handled_at DESC" : "r.created_at") + ", r.id")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> new RefundRequest(rs.getObject("id", UUID.class), rs.getObject("material_id", UUID.class),
            ExamRefundReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant(),
            handled ? rs.getTimestamp("handled_at").toInstant() : null, rs.getString("handled_by"), rs.getObject("approved", Boolean.class),
            rs.getTimestamp("purchased_at").toInstant(), rs.getInt("price"), rs.getInt("seller_amount"),
            new Reporter(rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("name"))))
        .list();
    return new PageImpl<>(found, pageable, jdbcClient.sql("SELECT count(*)" + where).query(Long.class).single());
  }
}
