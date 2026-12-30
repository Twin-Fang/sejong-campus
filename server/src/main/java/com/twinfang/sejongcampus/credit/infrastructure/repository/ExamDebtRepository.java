package com.twinfang.sejongcampus.credit.infrastructure.repository;

import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 판매자의 지갑 행을 잠근 뒤에 읽고 써야 동시에 팔리고 환불돼도 틀어지지 않는다
@Repository
@RequiredArgsConstructor
public class ExamDebtRepository {

  private final JdbcClient jdbcClient;

  public int find(String studentHash) {
    return jdbcClient.sql("SELECT amount FROM exam_seller_debt WHERE student_hash = :studentHash")
        .param("studentHash", studentHash)
        .query(Integer.class)
        .optional()
        .orElse(0);
  }

  public void save(String studentHash, int amount) {
    jdbcClient.sql("""
            INSERT INTO exam_seller_debt (student_hash, amount) VALUES (:studentHash, :amount)
            ON CONFLICT (student_hash) DO UPDATE SET amount = excluded.amount""")
        .param("studentHash", studentHash)
        .param("amount", amount)
        .update();
  }
}
