package com.twinfang.sejongcampus.official.infrastructure.repository;

import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.official.application.dto.response.AdminOfficialContentResponse;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 관리자가 보는, 단체의 이름으로 올린 것. 숨겼거나 운영자가 지운 것도 준다 */
@Repository
@RequiredArgsConstructor
public class OfficialContentRepository {

  private final JdbcClient jdbcClient;

  public Page<AdminOfficialContentResponse> find(UUID accountId, FeedTarget target, Pageable pageable) {
    List<AdminOfficialContentResponse> found = jdbcClient.sql("""
            SELECT t.id, t.content, t.created_at, t.hidden, t.hidden_reason, t.deleted_at,
              m.id AS uploader_id, m.student_id AS uploader_student_id, m.name AS uploader_name, d.name AS deleted_by,
              (SELECT count(*) FROM feed_report r WHERE r.%s = t.id AND r.handled_at IS NULL) AS report_count
            FROM %s t LEFT JOIN member m ON m.id = t.posted_by LEFT JOIN member d ON d.id = t.deleted_by
            WHERE t.account_id = :accountId ORDER BY t.created_at DESC, t.id LIMIT :size OFFSET :offset"""
            .formatted(target.getReportColumn(), target.getTable()))
        .param("accountId", accountId).param("size", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> AdminOfficialContentResponse.read(rs)).list();
    long total = jdbcClient.sql("SELECT count(*) FROM " + target.getTable() + " WHERE account_id = :accountId").param("accountId", accountId)
        .query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }
}
