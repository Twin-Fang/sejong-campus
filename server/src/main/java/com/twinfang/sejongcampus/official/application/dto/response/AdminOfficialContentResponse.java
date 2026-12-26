package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

/** 단체의 이름으로 올린 글, 스토리, 댓글 하나. uploader는 실제로 올린 학생이고 탈퇴했으면 null이다. deletedBy는 지운 운영자의 이름이다 */
public record AdminOfficialContentResponse(UUID id, String content, Instant createdAt, boolean hidden, String hiddenReason, Instant deletedAt,
    String deletedBy, Uploader uploader, int reportCount, List<FileResponse> files) {

  public record Uploader(UUID memberId, String studentId, String name) {
  }

  public static AdminOfficialContentResponse read(ResultSet rs) throws SQLException {
    UUID uploaderId = rs.getObject("uploader_id", UUID.class);
    OffsetDateTime deletedAt = rs.getObject("deleted_at", OffsetDateTime.class);
    return new AdminOfficialContentResponse(rs.getObject("id", UUID.class), rs.getString("content"), rs.getTimestamp("created_at").toInstant(),
        rs.getBoolean("hidden"), rs.getString("hidden_reason"), deletedAt == null ? null : deletedAt.toInstant(), rs.getString("deleted_by"),
        uploaderId == null ? null : new Uploader(uploaderId, rs.getString("uploader_student_id"), rs.getString("uploader_name")),
        rs.getInt("report_count"), List.of());
  }

  public AdminOfficialContentResponse withFiles(List<FileResponse> files) {
    return new AdminOfficialContentResponse(id, content, createdAt, hidden, hiddenReason, deletedAt, deletedBy, uploader, reportCount, files);
  }
}
