package com.twinfang.sejongcampus.popup.infrastructure.repository;

import com.twinfang.sejongcampus.popup.application.dto.request.PopupNoticeRequest;
import com.twinfang.sejongcampus.popup.application.dto.response.AdminPopupNoticeResponse;
import com.twinfang.sejongcampus.popup.application.dto.response.PopupNoticeResponse;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class PopupNoticeRepository {

  private final JdbcClient jdbcClient;

  // 지금 보여 줄 공지. 최근에 시작한 것부터 준다
  public List<PopupNoticeResponse> findOpen() {
    return jdbcClient.sql("""
            SELECT id, title, body, url FROM popup_notice WHERE enabled AND starts_at <= now() AND ends_at > now()
            ORDER BY starts_at DESC, created_at DESC""")
        .query(PopupNoticeResponse.class)
        .list();
  }

  public List<AdminPopupNoticeResponse> findAll() {
    return jdbcClient.sql("SELECT * FROM popup_notice ORDER BY created_at DESC")
        .query((rs, row) -> new AdminPopupNoticeResponse(rs.getObject("id", UUID.class), rs.getString("title"),
            rs.getString("body"), rs.getString("url"), rs.getObject("starts_at", OffsetDateTime.class).toInstant(),
            rs.getObject("ends_at", OffsetDateTime.class).toInstant(), rs.getBoolean("enabled")))
        .list();
  }

  public void create(PopupNoticeRequest request, String createdBy) {
    bind(jdbcClient.sql("""
            INSERT INTO popup_notice (title, body, url, starts_at, ends_at, enabled, created_by)
            VALUES (:title, :body, :url, :startsAt, :endsAt, :enabled, :createdBy)"""), request)
        .param("createdBy", createdBy)
        .update();
  }

  public boolean update(UUID id, PopupNoticeRequest request) {
    return bind(jdbcClient.sql("""
            UPDATE popup_notice SET title = :title, body = :body, url = :url, starts_at = :startsAt, ends_at = :endsAt,
                enabled = :enabled
            WHERE id = :id"""), request)
        .param("id", id)
        .update() == 1;
  }

  private JdbcClient.StatementSpec bind(JdbcClient.StatementSpec statement, PopupNoticeRequest request) {
    return statement
        .param("title", request.title().strip())
        .param("body", request.body().strip())
        .param("url", request.url().isEmpty() ? null : request.url())
        .param("startsAt", request.startsAt().atOffset(ZoneOffset.UTC))
        .param("endsAt", request.endsAt().atOffset(ZoneOffset.UTC))
        .param("enabled", request.enabled());
  }
}
