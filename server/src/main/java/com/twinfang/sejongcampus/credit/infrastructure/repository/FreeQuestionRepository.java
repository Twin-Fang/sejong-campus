package com.twinfang.sejongcampus.credit.infrastructure.repository;

import java.time.LocalDate;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 탈퇴하고 다시 가입해도 같은 날 무료 질문이 다시 생기지 않게 학번 해시로 센다
@Repository
@RequiredArgsConstructor
public class FreeQuestionRepository {

  private final JdbcClient jdbcClient;

  // 남은 무료 질문이 없으면 false다. 한 문장이라 동시에 물어도 limit보다 많이 쓰지 못한다
  public boolean use(String studentHash, LocalDate day, int limit) {
    return limit > 0 && jdbcClient.sql("""
            INSERT INTO free_question (student_hash, used_on, used) VALUES (:studentHash, :day, 1)
            ON CONFLICT (student_hash, used_on) DO UPDATE SET used = free_question.used + 1 WHERE free_question.used < :limit""")
        .param("studentHash", studentHash)
        .param("day", day)
        .param("limit", limit)
        .update() == 1;
  }

  public void giveBack(String studentHash, LocalDate day) {
    jdbcClient.sql("UPDATE free_question SET used = used - 1 WHERE student_hash = :studentHash AND used_on = :day AND used > 0")
        .param("studentHash", studentHash)
        .param("day", day)
        .update();
  }

  public int countUsed(String studentHash, LocalDate day) {
    return jdbcClient.sql("SELECT used FROM free_question WHERE student_hash = :studentHash AND used_on = :day")
        .param("studentHash", studentHash)
        .param("day", day)
        .query(Integer.class)
        .optional()
        .orElse(0);
  }

  public long countBetween(LocalDate from, LocalDate to) {
    return jdbcClient.sql("SELECT coalesce(sum(used), 0) FROM free_question WHERE used_on BETWEEN :from AND :to")
        .param("from", from)
        .param("to", to)
        .query(Long.class)
        .single();
  }
}
