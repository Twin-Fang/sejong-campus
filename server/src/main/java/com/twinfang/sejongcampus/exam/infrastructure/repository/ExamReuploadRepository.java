package com.twinfang.sejongcampus.exam.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import com.twinfang.sejongcampus.exam.core.ExamPageHash;
import java.sql.Types;
import java.time.Instant;
import java.util.Collection;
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

/** 이미 있는 족보를 다시 올린 것을 찾고 기록한다 */
@Repository
@RequiredArgsConstructor
public class ExamReuploadRepository {

  private final JdbcClient jdbcClient;

  // sourceId는 구매 기록이 지워졌으면 null이다
  public record Reupload(UUID fileId, UUID sourceId) {
  }

  // fileId와 fileName은 파일을 지운 뒤에는 null이다. buyer는 코드를 읽지 못했거나 산 학생이 탈퇴했으면 null이다
  public record Block(UUID id, String courseName, UUID sourceId, Reporter member, UUID fileId, String fileName, boolean hasCode, Reporter buyer,
      Instant purchasedAt, Instant createdAt, Instant handledAt, String handledBy, boolean allowed) {
  }

  // fileId와 page, sourceFileId와 sourcePage는 처음 비슷한 쪽이다. 쪽은 0부터 센다
  public record Similarity(UUID id, UUID materialId, UUID sourceId, int similarPages, UUID fileId, int page, UUID sourceFileId, int sourcePage,
      Instant createdAt) {
  }

  public record StoredPage(UUID fileId, ExamPageHash hash) {
  }

  public record PendingFile(UUID id, UUID materialId) {
  }

  /** 삭제를 확정한 자료는 자기 것이라도 다시 올릴 수 없다. 관리자가 문제없다고 한 파일은 뺀다 */
  public List<Reupload> findReuploads(UUID memberId, Collection<UUID> fileIds) {
    return jdbcClient.sql("""
            SELECT f.id AS file_id, coalesce(bought.id, same.id) AS source_id
            FROM stored_file f
            LEFT JOIN exam_purchase p ON p.id = f.exam_purchase_id
            LEFT JOIN exam_material bought ON bought.id = p.material_id
            LEFT JOIN LATERAL (
              SELECT e.id FROM stored_file o JOIN exam_material e ON e.id = o.target_id
              WHERE o.purpose = 'EXAM_MATERIAL' AND o.sha256 = f.sha256
                AND (e.seller_id IS DISTINCT FROM :memberId OR e.removed_at IS NOT NULL)
              ORDER BY e.created_at LIMIT 1) same ON true
            WHERE f.id IN (:fileIds) AND f.owner_id = :memberId AND f.purpose = 'EXAM_MATERIAL'
              AND (same.id IS NOT NULL OR (f.exam_purchase_id IS NOT NULL
                AND (bought.seller_id IS DISTINCT FROM :memberId OR bought.removed_at IS NOT NULL)))
              AND NOT EXISTS (SELECT 1 FROM exam_block b JOIN stored_file o ON o.id = b.file_id
                WHERE b.member_id = :memberId AND b.allowed AND o.sha256 = f.sha256)""")
        .param("memberId", memberId)
        .param("fileIds", fileIds)
        .query(Reupload.class)
        .list();
  }

  // 관리자가 볼 때까지 파일을 지우지 않는다
  public void createBlock(UUID memberId, String courseName, Reupload reupload) {
    jdbcClient.sql("""
            INSERT INTO exam_block (file_id, member_id, course_name, source_id) VALUES (:fileId, :memberId, :courseName, :sourceId)
            ON CONFLICT (file_id) DO NOTHING""")
        .param("fileId", reupload.fileId())
        .param("memberId", memberId)
        .param("courseName", courseName)
        .param("sourceId", reupload.sourceId(), Types.OTHER)
        .update();
    jdbcClient.sql("UPDATE stored_file SET kept = true WHERE id = :fileId").param("fileId", reupload.fileId()).update();
  }

  public Page<Block> findBlocks(boolean handled, Pageable pageable) {
    String where = " FROM exam_block b WHERE b.handled_at IS " + (handled ? "NOT NULL" : "NULL");
    List<Block> found = jdbcClient.sql("""
            SELECT b.*, f.exam_purchase_id IS NOT NULL AS has_code, f.original_name, f.kept,
              m.student_id, m.name, p.buyer_id, p.created_at AS purchased_at, buyer.student_id AS buyer_student_id, buyer.name AS buyer_name
            FROM (SELECT b.*""" + where + """
             ORDER BY b.created_at DESC, b.id LIMIT :limit OFFSET :offset) b
            JOIN stored_file f ON f.id = b.file_id
            JOIN member m ON m.id = b.member_id
            LEFT JOIN exam_purchase p ON p.id = f.exam_purchase_id
            LEFT JOIN member buyer ON buyer.id = p.buyer_id
            ORDER BY b.created_at DESC, b.id""")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> {
          UUID buyerId = rs.getObject("buyer_id", UUID.class);
          boolean kept = rs.getBoolean("kept");
          return new Block(rs.getObject("id", UUID.class), rs.getString("course_name"), rs.getObject("source_id", UUID.class),
              new Reporter(rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("name")),
              kept ? rs.getObject("file_id", UUID.class) : null, kept ? rs.getString("original_name") : null, rs.getBoolean("has_code"),
              buyerId == null ? null : new Reporter(buyerId, rs.getString("buyer_student_id"), rs.getString("buyer_name")),
              buyerId == null ? null : rs.getTimestamp("purchased_at").toInstant(), rs.getTimestamp("created_at").toInstant(),
              handled ? rs.getTimestamp("handled_at").toInstant() : null, rs.getString("handled_by"), rs.getBoolean("allowed"));
        })
        .list();
    return new PageImpl<>(found, pageable, jdbcClient.sql("SELECT count(*)" + where).query(Long.class).single());
  }

  /** 처리한 뒤에는 막은 파일을 남기지 않는다. 막힌 학생의 학번과 과목 이름을 준다 */
  public Optional<Map.Entry<String, String>> handleBlock(UUID id, boolean allowed, String admin) {
    return jdbcClient.sql("""
            WITH handled AS (UPDATE exam_block SET handled_at = now(), handled_by = :admin, allowed = :allowed
                WHERE id = :id AND handled_at IS NULL RETURNING file_id, member_id, course_name),
              released AS (UPDATE stored_file SET kept = false WHERE id IN (SELECT file_id FROM handled))
            SELECT m.student_id, h.course_name FROM handled h JOIN member m ON m.id = h.member_id""")
        .param("id", id)
        .param("allowed", allowed)
        .param("admin", admin)
        .query((rs, row) -> Map.entry(rs.getString(1), rs.getString(2)))
        .optional();
  }

  /** 아직 비교하지 않은 파일 하나를 맡는다. 서버 두 대가 함께 돌아도 같은 파일을 맡지 않는다 */
  public Optional<PendingFile> claimFile() {
    return jdbcClient.sql("""
            UPDATE stored_file SET fingerprinted_at = now() WHERE id = (
              SELECT f.id FROM stored_file f JOIN exam_material e ON e.id = f.target_id
              WHERE f.purpose = 'EXAM_MATERIAL' AND f.fingerprinted_at IS NULL AND f.deleted_at IS NULL
              ORDER BY e.created_at, f.sort_order LIMIT 1 FOR UPDATE OF f SKIP LOCKED)
            RETURNING id, target_id AS material_id""")
        .query(PendingFile.class)
        .optional();
  }

  public void savePages(UUID fileId, List<ExamPageHash> pages) {
    pages.forEach(page -> jdbcClient.sql("INSERT INTO exam_page_hash (file_id, page, image_hash, text_hash) VALUES (:fileId, :page, :image, :text)")
        .param("fileId", fileId)
        .param("page", page.page())
        .param("image", page.image())
        .param("text", page.text(), Types.BINARY)
        .update());
  }

  /** 다른 학생이 먼저 올린 족보의 쪽들을 족보마다 묶어 준다 */
  public Map<UUID, List<StoredPage>> findEarlierPages(UUID materialId) {
    return jdbcClient.sql("""
            SELECT f.target_id, f.id, h.page, h.image_hash, h.text_hash
            FROM exam_page_hash h JOIN stored_file f ON f.id = h.file_id JOIN exam_material e ON e.id = f.target_id
              JOIN exam_material mine ON mine.id = :materialId
            WHERE e.created_at < mine.created_at AND (e.seller_id IS NULL OR e.seller_id IS DISTINCT FROM mine.seller_id)
            ORDER BY f.sort_order, h.page""")
        .param("materialId", materialId)
        .query((rs, row) -> Map.entry(rs.getObject(1, UUID.class), new StoredPage(rs.getObject(2, UUID.class),
            new ExamPageHash(rs.getInt(3), rs.getBytes(4), rs.getBytes(5)))))
        .list().stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  public void addSimilarity(UUID materialId, UUID sourceId, int similarPages, StoredPage page, StoredPage sourcePage) {
    jdbcClient.sql("""
            INSERT INTO exam_similarity (material_id, source_id, similar_pages, file_id, page, source_file_id, source_page)
            VALUES (:materialId, :sourceId, :similarPages, :fileId, :page, :sourceFileId, :sourcePage)
            ON CONFLICT (material_id, source_id) DO UPDATE SET similar_pages = exam_similarity.similar_pages + excluded.similar_pages""")
        .param("materialId", materialId)
        .param("sourceId", sourceId)
        .param("similarPages", similarPages)
        .param("fileId", page.fileId())
        .param("page", page.hash().page())
        .param("sourceFileId", sourcePage.fileId())
        .param("sourcePage", sourcePage.hash().page())
        .update();
  }

  /** 둘 중 하나라도 삭제를 확정했으면 처리한 것으로 본다 */
  public Page<Similarity> findSimilarities(Pageable pageable) {
    String from = """
         FROM exam_similarity s JOIN exam_material e ON e.id = s.material_id JOIN exam_material o ON o.id = s.source_id
        WHERE s.handled_at IS NULL AND e.removed_at IS NULL AND o.removed_at IS NULL""";
    List<Similarity> found = jdbcClient.sql("SELECT s.*" + from
            + " ORDER BY s.created_at DESC, s.id LIMIT :limit OFFSET :offset")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(Similarity.class)
        .list();
    return new PageImpl<>(found, pageable, jdbcClient.sql("SELECT count(*)" + from).query(Long.class).single());
  }

  /** 처리한 족보의 id를 준다 */
  public Optional<UUID> dismissSimilarity(UUID id) {
    return jdbcClient.sql("UPDATE exam_similarity SET handled_at = now() WHERE id = :id AND handled_at IS NULL RETURNING material_id")
        .param("id", id)
        .query(UUID.class)
        .optional();
  }
}
