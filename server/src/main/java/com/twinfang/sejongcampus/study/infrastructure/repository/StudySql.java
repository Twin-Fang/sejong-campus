package com.twinfang.sejongcampus.study.infrastructure.repository;

/** 공부 기록 s의 시간을 세는 SQL. 서버가 늦게 끝내도 한도를 넘기거나 앱을 나간 뒤의 시간은 세지 않는다 */
final class StudySql {

  static final String LIMIT_AT = "(s.confirmed_at + INTERVAL '3 hours')";
  /** 앱을 나가 10초 안에 돌아오지 않았다 */
  static final String IS_GONE = "coalesce(s.left_at + INTERVAL '10 seconds' <= now(), FALSE)";
  static final String RUNNING = "(s.ended_at IS NULL AND " + LIMIT_AT + " > now() AND NOT " + IS_GONE + ")";
  /** 여기까지 센다 */
  static final String COUNTED_UNTIL = "coalesce(s.ended_at, least(CASE WHEN " + IS_GONE + " THEN s.left_at ELSE now() END, " + LIMIT_AT + "))";
  /** 도는 중이면 null이다 */
  static final String ENDED_AT = "CASE WHEN " + RUNNING + " THEN NULL ELSE " + COUNTED_UNTIL + " END";
  /** 도는 중이면 null이다. 까닭을 남기지 않는 이전 서버가 끝낸 기록은 직접 끝낸 것으로 본다 */
  static final String END_REASON = "CASE WHEN " + RUNNING + " THEN NULL ELSE coalesce(s.end_reason, " + endReason("'STOP'") + ") END";

  private StudySql() {
  }

  /** 지금 끝내는 까닭. 이미 나갔거나 한도를 넘겼으면 그것이 먼저다 */
  static String endReason(String otherwise) {
    return "CASE WHEN s.ended_at IS NULL AND " + IS_GONE + " THEN 'LEFT' WHEN s.ended_at IS NULL AND " + LIMIT_AT + " <= now() THEN 'LIMIT' ELSE " + otherwise + " END";
  }

  /** 그 시각부터 지금까지 공부한 초의 합 */
  static String sumSince(String from) {
    return "floor(coalesce(sum(extract(epoch FROM greatest(" + COUNTED_UNTIL + " - greatest(s.started_at, " + from + "), INTERVAL '0'))), 0))::bigint";
  }
}
