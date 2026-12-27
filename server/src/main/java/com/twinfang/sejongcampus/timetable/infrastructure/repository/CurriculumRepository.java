package com.twinfang.sejongcampus.timetable.infrastructure.repository;

import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.Optional;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class CurriculumRepository {

  private final JdbcClient jdbcClient;

  public record Upload(String content, String uploadedBy, Instant createdAt) {
  }

  public void save(String content, String uploadedBy) {
    jdbcClient.sql("INSERT INTO curriculum (content, uploaded_by) VALUES (:content, :uploadedBy)")
        .param("content", content).param("uploadedBy", uploadedBy).update();
  }

  public Optional<Instant> findLatestUploadedAt() {
    return jdbcClient.sql("SELECT created_at FROM curriculum ORDER BY id DESC LIMIT 1").query(OffsetDateTime.class).optional().map(OffsetDateTime::toInstant);
  }

  public Optional<Upload> findLatest() {
    return jdbcClient.sql("SELECT content, uploaded_by, created_at FROM curriculum ORDER BY id DESC LIMIT 1")
        .query((row, number) -> new Upload(row.getString("content"), row.getString("uploaded_by"), row.getTimestamp("created_at").toInstant()))
        .optional();
  }
}
