package com.twinfang.sejongcampus.study.infrastructure.repository;

/** 공부 기록 s의 시간을 세는 SQL. 서버가 늦게 끝내도 한도를 넘긴 시간은 세지 않는다 */
final class StudySql {

  static final String LIMIT_AT = "(s.confirmed_at + INTERVAL '3 hours')";
  static final String RUNNING = "(s.ended_at IS NULL AND " + LIMIT_AT + " > now())";
  /** 여기까지 센다 */
  static final String COUNTED_UNTIL = "coalesce(s.ended_at, least(now(), " + LIMIT_AT + "))";
  /** 도는 중이면 null이다 */
  static final String ENDED_AT = "CASE WHEN " + RUNNING + " THEN NULL ELSE " + COUNTED_UNTIL + " END";

  private StudySql() {
  }

  /** 그 시각부터 지금까지 공부한 초의 합 */
  static String sumSince(String from) {
    return "floor(coalesce(sum(extract(epoch FROM greatest(" + COUNTED_UNTIL + " - greatest(s.started_at, " + from + "), INTERVAL '0'))), 0))::bigint";
  }
}
