package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessageResponse;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class ServiceMessageRepository {

  // 앱에 기기를 등록했고 전체 알림과 서비스 공지를 켜 둔 학생
  private static final String RECIPIENTS = """
      SELECT DISTINCT d.member_id FROM push_device d LEFT JOIN notification_setting s ON s.member_id = d.member_id
      WHERE coalesce(s.enabled, TRUE) AND coalesce((s.options ->> 'SERVICE')::boolean, TRUE)
      """;
  private static final String COLUMNS = "id, title, body, sent_by, recipients, delivered, created_at";

  private final JdbcClient jdbcClient;

  public int countRecipients() {
    return jdbcClient.sql("SELECT count(*) FROM (" + RECIPIENTS + ") r").query(Integer.class).single();
  }

  public List<ServiceMessageResponse> findRecent() {
    return jdbcClient.sql("SELECT " + COLUMNS + " FROM service_message ORDER BY created_at DESC LIMIT 50")
        .query(ServiceMessageResponse.class)
        .list();
  }

  public UUID create(String title, String body, String sentBy) {
    return jdbcClient.sql("INSERT INTO service_message (title, body, sent_by) VALUES (:title, :body, :sentBy) RETURNING id")
        .param("title", title)
        .param("body", body)
        .param("sentBy", sentBy)
        .query(UUID.class)
        .single();
  }

  // 받을 학생의 알림함에 넣고 그 학생들을 돌려준다
  public List<UUID> addToInbox(UUID id) {
    return jdbcClient.sql("""
            INSERT INTO notification (member_id, type, sent_key, title, body)
            SELECT r.member_id, 'SERVICE', 'SERVICE:' || m.id, m.title, m.body
            FROM service_message m CROSS JOIN (""" + RECIPIENTS + ") r WHERE m.id = :id RETURNING member_id")
        .param("id", id)
        .query(UUID.class)
        .list();
  }

  public ServiceMessageResponse saveResult(UUID id, int recipients, int delivered) {
    return jdbcClient.sql("UPDATE service_message SET recipients = :recipients, delivered = :delivered WHERE id = :id RETURNING "
            + COLUMNS)
        .param("recipients", recipients)
        .param("delivered", delivered)
        .param("id", id)
        .query(ServiceMessageResponse.class)
        .single();
  }
}
