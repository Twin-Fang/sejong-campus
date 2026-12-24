package com.twinfang.sejongcampus.admin.infrastructure.repository;

import java.time.LocalDate;
import java.util.Map;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 이용 현황을 서울 날짜로 센다. 기록이 많아져도 모두 불러오지 않게 DB에서 묶는다
@Repository
@RequiredArgsConstructor
public class DashboardRepository {

  private static final String DAY = "(created_at AT TIME ZONE 'Asia/Seoul')::date";
  private static final String SINCE = " created_at >= CAST(:from AS date)::timestamp AT TIME ZONE 'Asia/Seoul' ";

  private final JdbcClient jdbcClient;

  private record DailyCount(LocalDate day, long count) {
  }

  // 일일 보상은 하루 첫 접속에 한 번만 주므로 받은 학생 수가 접속한 학생 수다
  public Map<LocalDate, Long> countVisitors(LocalDate from) {
    return countByDay("SELECT " + DAY + " AS day, count(DISTINCT member_id) AS count FROM credit_history WHERE type = 'DAILY' AND"
        + SINCE + "GROUP BY 1", from);
  }

  public Map<LocalDate, Long> countQuestions(LocalDate from) {
    return countByDay("SELECT " + DAY + " AS day, count(*) AS count FROM question_history WHERE" + SINCE + "GROUP BY 1", from);
  }

  public long countSuspendedStudents() {
    return jdbcClient.sql("""
            SELECT count(DISTINCT student_id) FROM suspension
            WHERE lifted_at IS NULL AND (ends_at IS NULL OR ends_at > now())""")
        .query(Long.class)
        .single();
  }

  private Map<LocalDate, Long> countByDay(String sql, LocalDate from) {
    return jdbcClient.sql(sql).param("from", from).query(DailyCount.class).list().stream()
        .collect(Collectors.toMap(DailyCount::day, DailyCount::count));
  }
}
