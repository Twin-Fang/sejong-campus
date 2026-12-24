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

  private static final String COLUMNS = "id, title, body, sent_by, recipients, delivered, created_at";

  private final JdbcClient jdbcClient;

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
