package com.twinfang.sejongcampus.payment.infrastructure.repository;

import com.twinfang.sejongcampus.payment.application.dto.response.AdminPaymentResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.ProductSalesResponse;
import com.twinfang.sejongcampus.payment.core.CreditProduct;
import com.twinfang.sejongcampus.payment.core.PaymentOrder;
import com.twinfang.sejongcampus.payment.core.PaymentStatus;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class PaymentOrderRepository {

  private static final String SELECT = """
      SELECT o.id, o.member_id, o.product, o.amount, o.credit, o.status, o.payment_key, o.created_at, o.paid_at,
        o.refund_amount, o.refund_credit, o.refund_key, o.refund_by, o.refunded_at
      FROM payment_order o
      """;

  private final JdbcClient jdbcClient;

  public void create(UUID id, UUID memberId, CreditProduct product, int amount, int credit) {
    jdbcClient.sql("""
            INSERT INTO payment_order (id, member_id, product, amount, credit, status)
            VALUES (:id, :memberId, :product, :amount, :credit, 'READY')""")
        .param("id", id)
        .param("memberId", memberId)
        .param("product", product.name())
        .param("amount", amount)
        .param("credit", credit)
        .update();
  }

  public Optional<PaymentOrder> findById(UUID id) {
    return find(id, "");
  }

  public Optional<PaymentOrder> findForUpdate(UUID id) {
    return find(id, " FOR UPDATE");
  }

  private Optional<PaymentOrder> find(UUID id, String lock) {
    return jdbcClient.sql(SELECT + "WHERE o.id = :id" + lock).param("id", id).query(PaymentOrder.class).optional();
  }

  public List<PaymentOrder> findPaid(UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE o.member_id = :memberId AND o.paid_at IS NOT NULL ORDER BY o.paid_at DESC")
        .param("memberId", memberId)
        .query(PaymentOrder.class)
        .list();
  }

  // 결제사에 물어봤지만 결과를 듣지 못한 주문
  public List<PaymentOrder> findUnsettled(OffsetDateTime since, OffsetDateTime until) {
    return jdbcClient.sql(SELECT + """
            WHERE o.status = 'REFUNDING'
              OR (o.status = 'READY' AND o.payment_key IS NOT NULL AND o.created_at BETWEEN :since AND :until)
            ORDER BY o.created_at LIMIT 100""")
        .param("since", since)
        .param("until", until)
        .query(PaymentOrder.class)
        .list();
  }

  public void savePaymentKey(UUID id, String paymentKey) {
    jdbcClient.sql("UPDATE payment_order SET payment_key = :paymentKey WHERE id = :id AND status = 'READY'")
        .param("id", id)
        .param("paymentKey", paymentKey)
        .update();
  }

  public void markPaid(UUID id, String paymentKey) {
    jdbcClient.sql("UPDATE payment_order SET status = 'PAID', payment_key = :paymentKey, paid_at = now() WHERE id = :id")
        .param("id", id)
        .param("paymentKey", paymentKey)
        .update();
  }

  public void startRefund(UUID id, int amount, int credit, String refundBy) {
    jdbcClient.sql("""
            UPDATE payment_order SET status = 'REFUNDING', refund_amount = :amount, refund_credit = :credit, refund_by = :refundBy,
              refund_key = gen_random_uuid()
            WHERE id = :id""")
        .param("id", id)
        .param("amount", amount)
        .param("credit", credit)
        .param("refundBy", refundBy)
        .update();
  }

  public void finishRefund(UUID id) {
    jdbcClient.sql("UPDATE payment_order SET status = 'REFUNDED', refunded_at = now() WHERE id = :id").param("id", id).update();
  }

  public void undoRefund(UUID id) {
    jdbcClient.sql("""
            UPDATE payment_order SET status = 'PAID', refund_amount = 0, refund_credit = 0, refund_by = NULL WHERE id = :id""")
        .param("id", id)
        .update();
  }

  public Page<AdminPaymentResponse> findAllPaid(Pageable pageable) {
    List<AdminPaymentResponse> found = jdbcClient.sql("""
            SELECT o.id, o.member_id, m.name, m.student_id, o.product, o.amount, o.credit, o.status, o.paid_at,
              o.refund_amount, o.refund_credit, o.refund_by, o.refunded_at
            FROM payment_order o LEFT JOIN member m ON m.id = o.member_id
            WHERE o.paid_at IS NOT NULL ORDER BY o.paid_at DESC, o.id LIMIT :limit OFFSET :offset""")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminPaymentResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM payment_order WHERE paid_at IS NOT NULL").query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public List<ProductSalesResponse> sumByProduct() {
    return jdbcClient.sql("""
            SELECT product, count(*) AS count, sum(amount) AS amount, sum(refund_amount) AS refund_amount
            FROM payment_order WHERE paid_at IS NOT NULL GROUP BY product""")
        .query(ProductSalesResponse.class)
        .list();
  }
}
