package com.twinfang.sejongcampus.exam.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamCreateRequest;
import com.twinfang.sejongcampus.exam.application.dto.request.TakedownRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse.Report;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse.Takedown;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamSummaryResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.TakedownTargetResponse;
import com.twinfang.sejongcampus.exam.core.ExamKind;
import com.twinfang.sejongcampus.exam.core.ExamView;
import java.sql.Types;
import java.time.Instant;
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
public class ExamRepository {

  // seller_id가 비면 탈퇴한 판매자라 더 팔 수 없다
  private static final String ON_SALE = "(e.stopped_at IS NULL AND e.hidden_at IS NULL AND e.seller_id IS NOT NULL)";
  private static final String SUMMARY = """
      e.id, e.kind, e.course_name, e.instructor, e.term_name, e.created_at, e.hidden_at IS NOT NULL AS hidden, %s AS on_sale,
        (SELECT count(*) FROM exam_like l WHERE l.material_id = e.id AND NOT l.disliked) AS like_count,
        (SELECT count(*) FROM exam_like l WHERE l.material_id = e.id AND l.disliked) AS dislike_count,
        (SELECT count(*) FROM exam_purchase p WHERE p.material_id = e.id AND p.refunded_at IS NULL) AS sales_count
      """.formatted(ON_SALE);
  private static final String MATCHES = SearchSql.matches("e.course_name", "e.instructor", "e.course_number");

  private final JdbcClient jdbcClient;

  public record Material(UUID id, UUID sellerId, String courseNumber, String courseName, String description, boolean onSale,
      Instant hiddenAt, Instant removedAt, String handledBy, boolean hasPreview) {
  }

  public UUID create(UUID sellerId, String courseName, String termName, ExamCreateRequest request, byte[] preview) {
    return jdbcClient.sql("""
            INSERT INTO exam_material (seller_id, kind, course_number, course_name, instructor, term_name, description, preview)
            VALUES (:sellerId, :kind, :courseNumber, :courseName, :instructor, :termName, :description, :preview) RETURNING id""")
        .param("sellerId", sellerId)
        .param("kind", request.kind().name())
        .param("courseNumber", request.courseNumber())
        .param("courseName", courseName)
        .param("instructor", request.instructor().strip())
        .param("termName", termName)
        .param("description", request.description().strip())
        .param("preview", preview, Types.BINARY)
        .query(UUID.class)
        .single();
  }

  public Page<ExamSummaryResponse> find(ExamView view, UUID memberId, SearchQuery query, ExamKind kind, Pageable pageable) {
    String where = " FROM exam_material e WHERE " + switch (view) {
      case ON_SALE -> ON_SALE;
      case PURCHASED -> """
          EXISTS (SELECT 1 FROM exam_purchase p WHERE p.material_id = e.id AND p.buyer_id = :memberId AND p.refunded_at IS NULL)""";
      case MINE -> "e.seller_id = :memberId";
      case REFUND -> ExamRefundRepository.STATUS + " IS NOT NULL";
    } + " AND (CAST(:memberId AS uuid) IS NOT NULL) AND (CAST(:kind AS text) IS NULL OR e.kind = :kind) AND" + MATCHES;
    String kindName = kind == null ? null : kind.name();
    List<ExamSummaryResponse> found = jdbcClient.sql(
            "SELECT " + SUMMARY + ", " + ExamRefundRepository.STATUS + " AS refund_status" + where + " ORDER BY e.created_at DESC, e.id LIMIT :limit OFFSET :offset")
        .param("memberId", memberId)
        .param("kind", kindName)
        .param("patterns", query.patternArray())
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(ExamSummaryResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*)" + where)
        .param("memberId", memberId)
        .param("kind", kindName)
        .param("patterns", query.patternArray())
        .query(Long.class)
        .single();
    return new PageImpl<>(found, pageable, total);
  }

  public ExamSummaryResponse getSummary(UUID id) {
    return jdbcClient.sql("SELECT " + SUMMARY + ", NULL AS refund_status FROM exam_material e WHERE e.id = :id")
        .param("id", id)
        .query(ExamSummaryResponse.class)
        .single();
  }

  public Optional<Material> findById(UUID id) {
    return findMaterial(id, "");
  }

  // 사는 도중에 숨기거나 두 번 사지 못하게 자료 행을 잠근다
  public Optional<Material> findForUpdate(UUID id) {
    return findMaterial(id, " FOR UPDATE");
  }

  private Optional<Material> findMaterial(UUID id, String lock) {
    return jdbcClient.sql("""
            SELECT e.id, e.seller_id, e.course_number, e.course_name, e.description, e.hidden_at, e.removed_at, e.handled_by,
              e.preview IS NOT NULL AS has_preview,
            """ + ON_SALE + " AS on_sale FROM exam_material e WHERE e.id = :id" + lock)
        .param("id", id)
        .query(Material.class)
        .optional();
  }

  public Optional<byte[]> findPreview(UUID id) {
    return jdbcClient.sql("SELECT preview FROM exam_material WHERE id = :id AND hidden_at IS NULL AND preview IS NOT NULL")
        .param("id", id)
        .query((rs, row) -> rs.getBytes(1))
        .optional();
  }

  public void setOnSale(UUID id, boolean onSale) {
    jdbcClient.sql("UPDATE exam_material SET stopped_at = CASE WHEN :onSale THEN NULL ELSE now() END WHERE id = :id")
        .param("id", id)
        .param("onSale", onSale)
        .update();
  }

  public boolean isOwned(UUID id, UUID memberId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM exam_purchase
            WHERE material_id = :id AND buyer_id = :memberId AND refunded_at IS NULL)""")
        .param("id", id)
        .param("memberId", memberId)
        .query(Boolean.class)
        .single();
  }

  public Optional<UUID> findPurchaseId(UUID id, UUID buyerId) {
    return jdbcClient.sql("SELECT id FROM exam_purchase WHERE material_id = :id AND buyer_id = :buyerId AND refunded_at IS NULL")
        .param("id", id)
        .param("buyerId", buyerId)
        .query(UUID.class)
        .optional();
  }

  public void createPurchase(UUID id, ExamPayment payment) {
    jdbcClient.sql("""
            INSERT INTO exam_purchase (material_id, buyer_id, paid_amount, earned_amount, seller_amount)
            VALUES (:id, :buyerId, :paid, :earned, :sellerAmount)""")
        .param("id", id)
        .param("buyerId", payment.buyerId())
        .param("paid", payment.paid())
        .param("earned", payment.earned())
        .param("sellerAmount", payment.sellerAmount())
        .update();
  }

  // 이미 환불했으면 비어 있다
  public Optional<ExamPayment> markRefunded(UUID purchaseId) {
    return jdbcClient.sql("""
            UPDATE exam_purchase SET refunded_at = now() WHERE id = :purchaseId AND refunded_at IS NULL
            RETURNING buyer_id, paid_amount AS paid, earned_amount AS earned, seller_amount""")
        .param("purchaseId", purchaseId)
        .query(ExamPayment.class)
        .optional();
  }

  // since 뒤에 산 것을 환불한 것으로 바꾸고 돌려줄 금액을 준다
  public List<ExamPayment> markRefunded(UUID id, OffsetDateTime since) {
    return jdbcClient.sql("""
            UPDATE exam_purchase SET refunded_at = now()
            WHERE material_id = :id AND refunded_at IS NULL AND created_at >= :since
            RETURNING buyer_id, paid_amount AS paid, earned_amount AS earned, seller_amount""")
        .param("id", id)
        .param("since", since)
        .query(ExamPayment.class)
        .list();
  }

  public boolean isRated(UUID id, UUID memberId, boolean disliked) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM exam_like
            WHERE material_id = :id AND member_id = :memberId AND disliked = :disliked)""")
        .param("id", id)
        .param("memberId", memberId)
        .param("disliked", disliked)
        .query(Boolean.class)
        .single();
  }

  // 좋아요와 싫어요는 하나만 남는다
  public void rate(UUID id, UUID memberId, boolean disliked) {
    jdbcClient.sql("""
            INSERT INTO exam_like (material_id, member_id, disliked) VALUES (:id, :memberId, :disliked)
            ON CONFLICT (material_id, member_id) DO UPDATE SET disliked = excluded.disliked""")
        .param("id", id)
        .param("memberId", memberId)
        .param("disliked", disliked)
        .update();
  }

  public void unrate(UUID id, UUID memberId, boolean disliked) {
    jdbcClient.sql("DELETE FROM exam_like WHERE material_id = :id AND member_id = :memberId AND disliked = :disliked")
        .param("id", id)
        .param("memberId", memberId)
        .param("disliked", disliked)
        .update();
  }

  public void report(UUID id, UUID memberId, String reason) {
    jdbcClient.sql("""
            INSERT INTO exam_report (material_id, member_id, reason) VALUES (:id, :memberId, :reason)
            ON CONFLICT DO NOTHING""")
        .param("id", id)
        .param("memberId", memberId)
        .param("reason", reason)
        .update();
  }

  public List<TakedownTargetResponse> findTakedownTargets(SearchQuery query, int limit) {
    return jdbcClient.sql("SELECT e.id, e.kind, e.course_name, e.instructor, e.term_name FROM exam_material e WHERE " + ON_SALE
            + " AND" + MATCHES + "ORDER BY e.created_at DESC LIMIT :limit")
        .param("patterns", query.patternArray())
        .param("limit", limit)
        .query(TakedownTargetResponse.class)
        .list();
  }

  public int countTakedownsSince(String address, OffsetDateTime since) {
    return jdbcClient.sql("SELECT count(*) FROM exam_takedown_request WHERE address = :address AND created_at >= :since")
        .param("address", address)
        .param("since", since)
        .query(Integer.class)
        .single();
  }

  public void createTakedown(TakedownRequest request, String address) {
    jdbcClient.sql("""
            INSERT INTO exam_takedown_request (material_id, name, email, reason, address)
            VALUES (:materialId, :name, :email, :reason, :address)""")
        .param("materialId", request.materialId())
        .param("name", request.name().strip())
        .param("email", request.email().strip())
        .param("reason", request.reason().strip())
        .param("address", address)
        .update();
  }

  public void hide(UUID id) {
    jdbcClient.sql("UPDATE exam_material SET hidden_at = coalesce(hidden_at, now()) WHERE id = :id").param("id", id).update();
  }

  public void restore(UUID id, String admin) {
    jdbcClient.sql("UPDATE exam_material SET hidden_at = NULL, handled_by = :admin WHERE id = :id")
        .param("id", id)
        .param("admin", admin)
        .update();
  }

  public void remove(UUID id, String admin) {
    jdbcClient.sql("""
            UPDATE exam_material SET hidden_at = coalesce(hidden_at, now()), removed_at = now(), handled_by = :admin
            WHERE id = :id""")
        .param("id", id)
        .param("admin", admin)
        .update();
  }

  public void handleRequests(UUID id) {
    jdbcClient.sql("UPDATE exam_report SET handled_at = now() WHERE material_id = :id AND handled_at IS NULL").param("id", id).update();
    jdbcClient.sql("UPDATE exam_takedown_request SET handled_at = now() WHERE material_id = :id AND handled_at IS NULL")
        .param("id", id).update();
  }

  public boolean hasMaterial(UUID sellerId, String courseNumber) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM exam_material
            WHERE seller_id = :sellerId AND course_number = :courseNumber AND removed_at IS NULL)""")
        .param("sellerId", sellerId)
        .param("courseNumber", courseNumber)
        .query(Boolean.class)
        .single();
  }

  public int countRemoved(UUID sellerId) {
    return jdbcClient.sql("SELECT count(*) FROM exam_material WHERE seller_id = :sellerId AND removed_at IS NOT NULL")
        .param("sellerId", sellerId)
        .query(Integer.class)
        .single();
  }

  // removed면 삭제를 확정한 자료를, 아니면 확인할 신고나 요청이 있거나 숨겨 둔 자료를 준다
  public Page<UUID> findForAdmin(boolean removed, Pageable pageable) {
    String where = " FROM exam_material e WHERE " + (removed ? "e.removed_at IS NOT NULL" : """
        e.removed_at IS NULL AND (e.hidden_at IS NOT NULL
          OR EXISTS (SELECT 1 FROM exam_report r WHERE r.material_id = e.id AND r.handled_at IS NULL)
          OR EXISTS (SELECT 1 FROM exam_takedown_request t WHERE t.material_id = e.id AND t.handled_at IS NULL))""");
    List<UUID> found = jdbcClient.sql("SELECT e.id" + where + " ORDER BY e.created_at DESC, e.id LIMIT :limit OFFSET :offset")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(UUID.class)
        .list();
    return new PageImpl<>(found, pageable, jdbcClient.sql("SELECT count(*)" + where).query(Long.class).single());
  }

  public List<Takedown> findTakedowns(UUID id) {
    return jdbcClient.sql("SELECT name, email, reason, created_at FROM exam_takedown_request WHERE material_id = :id ORDER BY created_at")
        .param("id", id)
        .query(Takedown.class)
        .list();
  }

  public List<Report> findReports(UUID id) {
    return jdbcClient.sql("SELECT t.reason, t.created_at," + ReporterSql.COLUMNS + "FROM exam_report t" + ReporterSql.JOIN
            + "WHERE t.material_id = :id ORDER BY t.created_at")
        .param("id", id)
        .query((rs, row) -> new Report(rs.getString("reason"), rs.getTimestamp("created_at").toInstant(), ReporterSql.read(rs)))
        .list();
  }
}
