package com.twinfang.sejongcampus.auth.infrastructure.repository;

import java.time.LocalDate;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class LoginFailureRepository {

  private final JdbcClient jdbcClient;

  public int count(String address, String studentId, LocalDate day) {
    return jdbcClient.sql("""
            SELECT failure_count FROM login_failure
            WHERE failed_on = :day AND address = :address AND student_id = :studentId""")
        .param("day", day)
        .param("address", address)
        .param("studentId", studentId)
        .query(Integer.class)
        .optional()
        .orElse(0);
  }

  public void increase(String address, String studentId, LocalDate day) {
    jdbcClient.sql("""
            INSERT INTO login_failure (address, student_id, failed_on, failure_count)
            VALUES (:address, :studentId, :day, 1)
            ON CONFLICT (failed_on, address, student_id)
              DO UPDATE SET failure_count = login_failure.failure_count + 1""")
        .param("address", address)
        .param("studentId", studentId)
        .param("day", day)
        .update();
  }

  public int delete(String studentId, LocalDate day) {
    return jdbcClient.sql("DELETE FROM login_failure WHERE failed_on = :day AND student_id = :studentId")
        .param("day", day)
        .param("studentId", studentId)
        .update();
  }

  public void deleteBefore(LocalDate day) {
    jdbcClient.sql("DELETE FROM login_failure WHERE failed_on < :day").param("day", day).update();
  }
}
