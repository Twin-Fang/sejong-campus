package com.twinfang.sejongcampus.search.infrastructure.repository;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 탈퇴하면 질문 기록이 지워져서, 그날 쓴 횟수만 학번으로 남긴다
@Repository
@RequiredArgsConstructor
public class WithdrawnQuestionUsageRepository {

  private final JdbcClient jdbcClient;

  public int count(UUID memberId, LocalDate day) {
    return jdbcClient.sql("""
            SELECT u.used FROM withdrawn_question_usage u JOIN member m ON m.student_id = u.student_id
            WHERE m.id = :memberId AND u.used_on = :day""")
        .param("memberId", memberId)
        .param("day", day)
        .query(Integer.class)
        .optional()
        .orElse(0);
  }

  // from 뒤에 남은 질문 기록 수를 더한다. 기록이 없으면 줄을 만들지 않는다.
  // 탈퇴 요청이 겹쳐도 두 번 더하지 않게 회원 행을 잠근다. 뒤의 요청은 지워진 회원을 읽지 못한다
  public void add(UUID memberId, LocalDate day, OffsetDateTime from) {
    jdbcClient.sql("""
            INSERT INTO withdrawn_question_usage (student_id, used_on, used)
            SELECT m.student_id, :day, count(*)
            FROM (SELECT id, student_id FROM member WHERE id = :memberId FOR UPDATE) m
            JOIN question_history q ON q.member_id = m.id AND q.created_at >= :from
            GROUP BY m.student_id
            ON CONFLICT (student_id, used_on)
              DO UPDATE SET used = withdrawn_question_usage.used + EXCLUDED.used""")
        .param("memberId", memberId)
        .param("day", day)
        .param("from", from)
        .update();
  }

  public void delete(String studentId) {
    jdbcClient.sql("DELETE FROM withdrawn_question_usage WHERE student_id = :studentId").param("studentId", studentId).update();
  }

  public void deleteBefore(LocalDate day) {
    jdbcClient.sql("DELETE FROM withdrawn_question_usage WHERE used_on < :day").param("day", day).update();
  }
}
