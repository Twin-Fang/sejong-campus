package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 서비스마다 쓴 수를 서울 날짜로 센다. 숨기거나 지운 표시만 한 것도 쓴 것이라 센다 */
@Repository
@RequiredArgsConstructor
public class UsageRepository {

  private static final String SERVICE_POST = 
      "(EXISTS (SELECT 1 FROM market_item i WHERE i.post_id = p.id) OR EXISTS (SELECT 1 FROM gathering g WHERE g.post_id = p.id))";
  private static final String CHAT_DOMAIN = Arrays.stream(ChatRoomKind.values())
      .map(kind -> "WHEN '%s' THEN '%s'".formatted(kind, kind.getDomain())).collect(Collectors.joining(" ", "CASE r.kind ", " END"));
  private static final String CHAT_MESSAGE =
      "chat_message s JOIN chat_room r ON r.id = s.room_id LEFT JOIN chat_participant a ON a.id = s.sender_id WHERE s.type = 'MESSAGE'";
  // 화면을 채우려고 넣은 예시 강의평과 족보는 학생이 쓴 것이 아니다
  private static final String NOT_SAMPLE = "NOT EXISTS (SELECT 1 FROM member m WHERE m.id = %s AND m.student_id LIKE 'sample-%%')";

  // 자리는 이름, 시각, 세는 것, 읽는 표다
  private static final List<Source> SOURCES = List.of(
      new Source("'MARKET_POST_' || i.type", "p.created_at", "*", "market_item i JOIN community_post p ON p.id = i.post_id WHERE i.type <> 'MEAL'"),
      new Source("'MARKET_JOIN_' || i.type", "t.created_at", "*", "market_participant t JOIN market_item i ON i.post_id = t.post_id WHERE i.type <> 'MEAL'"),
      new Source("'GATHER_POST_' || g.type", "p.created_at", "*", "gathering g JOIN community_post p ON p.id = g.post_id WHERE true"),
      new Source("'GATHER_JOIN_' || g.type", "t.created_at", "*", "gathering_participant t JOIN gathering g ON g.post_id = t.post_id WHERE true"),
      new Source("'CHAT_MESSAGE_' || " + CHAT_DOMAIN, "s.created_at", "*", CHAT_MESSAGE),
      new Source("'CHAT_STUDENT_' || " + CHAT_DOMAIN, "s.created_at", "a.member_id", CHAT_MESSAGE),
      new Source("'CHAT_ROOM_' || " + CHAT_DOMAIN, "s.created_at", "s.room_id", CHAT_MESSAGE),
      new Source("'COMMUNITY_POST_' || coalesce(b.space, 'NONE')", "p.created_at", "*",
          "community_post p JOIN community_board b ON b.id = p.board_id WHERE NOT " + SERVICE_POST),
      new Source("'COMMUNITY_COMMENT_' || coalesce(b.space, 'NONE')", "c.created_at", "*",
          "community_comment c JOIN community_post p ON p.id = c.post_id JOIN community_board b ON b.id = p.board_id WHERE NOT " + SERVICE_POST),
      new Source("'CLUB_POST_' || t.type", "t.created_at", "*", "club_post t WHERE true"),
      new Source("'CLUB_SAVE'", "t.created_at", "*", "saved_club t WHERE true"),
      new Source("'CLUB_MEMBER'", "t.created_at", "*", "club_member t WHERE true"),
      new Source("'QUESTION'", "t.created_at", "*", "question_history t WHERE true"),
      new Source("'COURSE_REVIEW'", "t.created_at", "*", "course_review t WHERE " + NOT_SAMPLE.formatted("t.member_id")),
      new Source("'EXAM_POST'", "t.created_at", "*", "exam_material t WHERE " + NOT_SAMPLE.formatted("t.seller_id")),
      new Source("'EXAM_PURCHASE'", "t.created_at", "*", "exam_purchase t WHERE true"));
  private static final String SQL = SOURCES.stream().map(Source::select).collect(Collectors.joining(" UNION ALL "));

  private final JdbcClient jdbcClient;

  /** day가 null이면 기간 전체다. recent가 거짓이면 앞 기간이고 전체만 준다 */
  public record Count(String name, boolean recent, LocalDate day, long count) {
  }

  // from에는 조건을 이어 붙일 수 있게 늘 WHERE가 있다. target이 *이면 모두 세고, 아니면 같은 것을 한 번만 센다
  private record Source(String name, String at, String target, String from) {

    String select() {
      boolean all = target.equals("*");
      return """
          SELECT name, recent, day, count(%s) AS count
          FROM (SELECT %s AS name, %s >= %s AS recent, (%s AT TIME ZONE 'Asia/Seoul')::date AS day%s FROM %s AND %s >= %s AND %s < %s) x
          GROUP BY GROUPING SETS ((name, recent, day), (name, recent)) HAVING recent OR day IS NULL
          """.formatted(all ? "*" : "DISTINCT target", name, at, midnight("from"), at, all ? "" : ", " + target + " AS target",
          from, at, midnight("previousFrom"), at, midnight("end"));
    }

    private static String midnight(String param) {
      return "CAST(:" + param + " AS date)::timestamp AT TIME ZONE 'Asia/Seoul'";
    }
  }

  /** previousFrom부터 from 전날까지가 앞 기간, from부터 end 전날까지가 고른 기간이다 */
  public List<Count> count(LocalDate previousFrom, LocalDate from, LocalDate end) {
    return jdbcClient.sql(SQL)
        .param("previousFrom", previousFrom)
        .param("from", from)
        .param("end", end)
        .query(Count.class)
        .list();
  }
}
