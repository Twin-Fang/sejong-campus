package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.application.dto.response.MemberActivityResponse;
import com.twinfang.sejongcampus.admin.core.MemberActivityKind;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.gather.core.GatherType;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 여러 기능의 표에서 학생이 한 일을 시간순으로 모은다. 한 일의 시각을 남기지 않는 강의평과 족보의 좋아요는 모을 수 없다 */
@Repository
@RequiredArgsConstructor
public class MemberActivityRepository {

  /** 모든 학생의 활동은 이 기간의 것만 읽는다. 한 학생의 활동은 기간을 두지 않는다 */
  private static final int RECENT_DAYS = 30;

  private static final String DISPLAY = """
      CASE %1$s.author_display WHEN 'ANONYMOUS' THEN '익명으로 썼어요' WHEN 'PARTIAL' THEN '이름을 가리고 썼어요' ELSE '이름을 공개하고 썼어요' END,
        CASE WHEN %1$s.hidden THEN '숨겼어요' END""";
  private static final String REASON = """
      CASE t.reason WHEN 'ABUSE' THEN '욕설이나 비방' WHEN 'SEXUAL' THEN '음란한 내용' WHEN 'SPAM' THEN '광고나 도배'
        WHEN 'PRIVACY' THEN '개인정보 노출' WHEN 'PROHIBITED_TRADE' THEN '금지된 거래' WHEN 'WRONG' THEN '틀린 내용'
        WHEN 'OUTDATED' THEN '지난 정보' WHEN 'INAPPROPRIATE' THEN '부적절한 표현' WHEN 'OTHER' THEN '다른 이유' ELSE t.reason END""";
  private static final String MARKET_TYPE = """
      CASE i.type WHEN 'USED_GOODS' THEN '중고거래' WHEN 'GROUP_BUY' THEN '공동구매' ELSE '심부름' END""";
  private static final String GATHER_TYPE = Arrays.stream(GatherType.values())
      .map(type -> "WHEN '%s' THEN '%s'".formatted(type, type.getLabel())).collect(Collectors.joining(" ", "CASE g.type ", " END"));

  // 표마다 회원이나 시각으로 먼저 좁히고 필요한 만큼만 읽은 뒤 합친다. 자리는 종류, 시각, 회원, 한 일, 대상, 덧붙이는 말, 쓴 글, 방, 읽는 표다
  private static final List<Source> SOURCES = List.of(
      new Source(MemberActivityKind.COMMUNITY, "p.created_at", "p.member_id", "'글을 썼어요'", "p.title",
          "concat_ws(' · ', b.name, " + DISPLAY.formatted("p") + ")", "p.content",
          "community_post p JOIN community_board b ON b.id = p.board_id WHERE NOT EXISTS (SELECT 1 FROM market_item i WHERE i.post_id = p.id)"
              + " AND NOT EXISTS (SELECT 1 FROM gathering g WHERE g.post_id = p.id)")
          .deletable("p.deleted_at", "p.id"),
      new Source(MemberActivityKind.COMMUNITY, "c.created_at", "c.member_id", "'댓글을 썼어요'", "p.title",
          "concat_ws(' · ', b.name, " + DISPLAY.formatted("c") + ")", "c.content",
          "community_comment c JOIN community_post p ON p.id = c.post_id JOIN community_board b ON b.id = p.board_id WHERE true")
          .deletable("c.deleted_at", "c.id"),
      new Source(MemberActivityKind.COMMUNITY, "t.created_at", "t.member_id", "'세종 앱 모음에 올렸어요'", "t.name", "t.summary", "t.description",
          "showcase t WHERE true")
          .deletable("t.deleted_at", "t.id"),
      new Source(MemberActivityKind.COMMUNITY, "t.created_at", "coalesce(t.member_id, t.posted_by)", "'학생 소식을 신청했어요'", "t.title", "coalesce(c.name, g.name)", "t.description",
          "student_news t LEFT JOIN club c ON c.id = t.club_id LEFT JOIN entry_group g ON g.id = t.group_id WHERE true")
          .deletable("t.deleted_at", "t.id"),
      new Source(MemberActivityKind.COMMUNITY, "t.created_at", "t.member_id", "'이모티콘을 신청했어요'", "t.name", "t.maker", "t.summary",
          "emoticon_pack t WHERE true"),
      new Source(MemberActivityKind.COMMUNITY, "t.created_at", "t.member_id", 
          "CASE WHEN EXISTS (SELECT 1 FROM shop_request q WHERE q.review_id = t.id) THEN '학교 주변 가게의 등록을 요청했어요' ELSE '학교 주변 가게에 한 줄을 썼어요' END", "s.query",
          "CASE t.author_display WHEN 'ANONYMOUS' THEN '익명으로 썼어요' WHEN 'PARTIAL' THEN '이름을 가리고 썼어요' ELSE '이름을 공개하고 썼어요' END", "t.content",
          "shop_review t JOIN shop s ON s.id = t.shop_id WHERE true")
          .deletable("t.deleted_at", "t.id"),
      new Source(MemberActivityKind.COMMUNITY, "t.created_at", "t.posted_by", "'단체의 제휴를 올렸어요'", "coalesce(s.query, t.name)", "a.name", "t.benefit",
          "shop_deal t LEFT JOIN shop s ON s.id = t.shop_id JOIN official_account a ON a.id = t.account_id WHERE true"),
      new Source(MemberActivityKind.LIKE, "t.created_at", "t.member_id", "'학교 주변 가게의 등록 요청을 추천했어요'", "s.query", "NULL", "NULL",
          "shop_request_vote t JOIN shop_request q ON q.id = t.request_id JOIN shop s ON s.id = q.shop_id WHERE true"),
      new Source(MemberActivityKind.LIKE, "t.created_at", "t.member_id", "'글을 좋아해요'", "p.title", "b.name", "NULL",
          "community_post_like t JOIN community_post p ON p.id = t.post_id JOIN community_board b ON b.id = p.board_id WHERE true"),
      new Source(MemberActivityKind.LIKE, "t.created_at", "t.member_id", "'댓글을 좋아해요'", "p.title", "b.name", "NULL",
          "community_comment_like t JOIN community_comment c ON c.id = t.comment_id JOIN community_post p ON p.id = c.post_id"
              + " JOIN community_board b ON b.id = p.board_id WHERE true"),
      new Source(MemberActivityKind.MARKET, "p.created_at", "p.member_id", "'장터에 글을 올렸어요'", "p.title",
          "concat_ws(' · ', " + MARKET_TYPE + ", " + DISPLAY.formatted("p") + ")", "p.content",
          "market_item i JOIN community_post p ON p.id = i.post_id WHERE i.type <> 'MEAL'")
          .deletable("p.deleted_at", "p.id"),
      new Source(MemberActivityKind.MARKET, "t.created_at", "t.member_id",
          "CASE i.type WHEN 'ERRAND' THEN '심부름에 지원했어요' ELSE '참여했어요' END", "p.title",
          "concat_ws(' · ', " + MARKET_TYPE + ", CASE WHEN t.selected THEN '맡기로 했어요' END)", "NULL",
          "market_participant t JOIN market_item i ON i.post_id = t.post_id JOIN community_post p ON p.id = i.post_id WHERE i.type <> 'MEAL'"),
      new Source(MemberActivityKind.GATHER, "p.created_at", "p.member_id", "'같이 하기에 글을 올렸어요'", "p.title",
          "concat_ws(' · ', " + GATHER_TYPE + ", CASE WHEN p.hidden THEN '숨겼어요' END)", "p.content",
          "gathering g JOIN community_post p ON p.id = g.post_id WHERE true")
          .deletable("p.deleted_at", "p.id"),
      new Source(MemberActivityKind.GATHER, "t.created_at", "t.member_id",
          "CASE WHEN g.approval THEN '지원했어요' ELSE '참여했어요' END", "p.title",
          "concat_ws(' · ', " + GATHER_TYPE + ", CASE WHEN g.approval AND t.selected THEN '함께하기로 했어요' END)", "nullif(t.message, '')",
          "gathering_participant t JOIN gathering g ON g.post_id = t.post_id JOIN community_post p ON p.id = g.post_id WHERE true"),
      new Source(MemberActivityKind.GATHER, "t.created_at", "p.member_id", "'함께하는 학생을 내보냈어요'", "p.title",
          "coalesce(o.student_id || ' ' || o.name, '탈퇴한 학생')", "NULL",
          "gathering_removal t JOIN community_post p ON p.id = t.post_id LEFT JOIN member o ON o.id = t.member_id WHERE true"),
      new Source(MemberActivityKind.GATHER, "t.created_at", "t.member_id", "'글쓴이가 내보냈어요'", "p.title", GATHER_TYPE, "NULL",
          "gathering_removal t JOIN gathering g ON g.post_id = t.post_id JOIN community_post p ON p.id = t.post_id WHERE true"),
      new Source(MemberActivityKind.GATHER, "t.restored_at", "p.member_id", "'내보낸 학생이 다시 참여할 수 있게 풀었어요'", "p.title",
          "coalesce(o.student_id || ' ' || o.name, '탈퇴한 학생')", "NULL",
          "gathering_removal t JOIN community_post p ON p.id = t.post_id LEFT JOIN member o ON o.id = t.member_id WHERE t.restored_at IS NOT NULL"),
      new Source(MemberActivityKind.GATHER, "t.restored_at", "t.member_id", "'글쓴이가 다시 참여할 수 있게 풀어 줬어요'", "p.title", GATHER_TYPE, "NULL",
          "gathering_removal t JOIN gathering g ON g.post_id = t.post_id JOIN community_post p ON p.id = t.post_id WHERE t.restored_at IS NOT NULL"),
      // 단체 방은 다시 들어온 것까지 안내로 남고, 1:1 방은 처음 들어온 때만 남는다
      new Source(MemberActivityKind.CHAT, "p.created_at", "p.member_id", "'채팅방에 들어왔어요'", "r.title", "'1:1 채팅'", "NULL", "r.id",
          "chat_participant p JOIN chat_room r ON r.id = p.room_id WHERE r.direct_key <> ''"),
      new Source(MemberActivityKind.CHAT, "s.created_at", "p.member_id",
          "CASE s.type WHEN 'JOINED' THEN '채팅방에 들어왔어요' ELSE '채팅방에서 나갔어요' END", "r.title",
          "CASE r.direct_key WHEN '' THEN '단체 채팅' ELSE '1:1 채팅' END", "NULL", "r.id",
          "chat_message s JOIN chat_participant p ON p.id = s.sender_id JOIN chat_room r ON r.id = s.room_id WHERE s.type IN ('JOINED', 'LEFT')"),
      new Source(MemberActivityKind.REVIEW, "t.created_at", "t.member_id", "'강의평을 썼어요'", "t.course_name",
          "concat_ws(' · ', t.instructor, t.rating || '점', CASE WHEN t.hidden_at IS NOT NULL THEN '숨겼어요' END)", "t.content",
          "course_review t WHERE true")
          .deletable("t.deleted_at", "t.id"),
      new Source(MemberActivityKind.EXAM, "t.created_at", "t.seller_id", "'족보를 올렸어요'", "t.course_name",
          "concat_ws(' · ', t.instructor, t.term_name, CASE WHEN t.removed_at IS NOT NULL THEN '삭제했어요'"
              + " WHEN t.hidden_at IS NOT NULL THEN '숨겼어요' END)", "t.description", "exam_material t WHERE true"),
      new Source(MemberActivityKind.EXAM, "t.created_at", "t.buyer_id", "'족보를 샀어요'", "e.course_name",
          "concat_ws(' · ', e.instructor, e.term_name, (t.paid_amount + t.earned_amount) || '크레딧')", "NULL",
          "exam_purchase t JOIN exam_material e ON e.id = t.material_id WHERE true"),
      new Source(MemberActivityKind.EXAM, "t.refunded_at", "t.buyer_id", "'산 족보를 환불받았어요'", "e.course_name",
          "concat_ws(' · ', e.instructor, e.term_name, (t.paid_amount + t.earned_amount) || '크레딧')", "NULL",
          "exam_purchase t JOIN exam_material e ON e.id = t.material_id WHERE t.refunded_at IS NOT NULL"),
      new Source(MemberActivityKind.CLUB, "t.created_at", "t.member_id", "'동아리 운영진을 신청했어요'", "c.name",
          "concat_ws(' · ', t.role, CASE t.status WHEN 'PENDING' THEN '확인하기 전이에요' WHEN 'APPROVED' THEN '승인했어요' ELSE '거절했어요' END)",
          "t.evidence", "club_application t JOIN club c ON c.id = t.club_id WHERE true"),
      new Source(MemberActivityKind.CLUB, "t.created_at", "t.member_id", "'동아리 글을 썼어요'", "t.title",
          "concat_ws(' · ', c.name, CASE WHEN t.hidden_at IS NOT NULL THEN '숨겼어요' END)", "t.content",
          "club_post t JOIN club c ON c.id = t.club_id WHERE true")
          .deletable("t.deleted_at", "t.id"),
      new Source(MemberActivityKind.SAVE, "t.created_at", "t.member_id", "'동아리를 저장했어요'", "c.name", "NULL", "NULL",
          "saved_club t JOIN club c ON c.id = t.club_id WHERE true"),
      new Source(MemberActivityKind.SAVE, "t.saved_at", "t.member_id", "'공지를 저장했어요'", "n.title", "NULL", "NULL",
          "saved_notice t JOIN notice n ON n.id = t.notice_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id",
          "CASE WHEN t.comment_id IS NULL THEN '글을 신고했어요' ELSE '댓글을 신고했어요' END", "coalesce(c.content, p.title)",
          "concat_ws(' · ', " + REASON + ", nullif(t.detail, ''))", "NULL",
          "community_report t LEFT JOIN community_post p ON p.id = t.post_id LEFT JOIN community_comment c ON c.id = t.comment_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id", "'채팅 메시지를 신고했어요'", "coalesce(nullif(s.content, ''), '사진')",
          "concat_ws(' · ', r.title, " + REASON + ", nullif(t.detail, ''))", "NULL", "r.id",
          "chat_report t JOIN chat_message s ON s.id = t.message_id JOIN chat_room r ON r.id = s.room_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id", "'프로필을 신고했어요'", "o.student_id || ' ' || o.name",
          "concat_ws(' · ', " + REASON + ", nullif(t.detail, ''))", "NULL",
          "profile_report t JOIN member o ON o.id = t.reported_member_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id", "'강의평을 신고했어요'", "v.course_name", "t.reason", "NULL",
          "course_review_report t JOIN course_review v ON v.id = t.review_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id", "'족보를 신고했어요'", "e.course_name", "t.reason", "NULL",
          "exam_report t JOIN exam_material e ON e.id = t.material_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id", "'학생 소식을 신고했어요'", "n.title",
          "CASE t.reason WHEN 'AD' THEN '광고 같아요' WHEN 'FALSE_INFO' THEN '내용이 사실과 달라요' WHEN 'COPYRIGHT' THEN '다른 사람의 사진이나 그림이에요'"
              + " ELSE '보기 불편한 내용이 있어요' END", "NULL", "student_news_report t JOIN student_news n ON n.id = t.news_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id",
          "CASE WHEN t.review_id IS NULL THEN '학교 주변 가게를 신고했어요' ELSE '가게의 한 줄 평을 신고했어요' END", "coalesce(w.content, s.query)",
          "concat_ws(' · ', CASE t.reason WHEN 'WRONG_INFO' THEN '정보가 달라요' WHEN 'CLOSED' THEN '문을 닫은 가게예요' WHEN 'DEAL_CHANGED' THEN '제휴 내용이 달라요' ELSE "
              + REASON + " END, nullif(t.detail, ''))", "NULL",
          "shop_report t LEFT JOIN shop_review w ON w.id = t.review_id LEFT JOIN shop s ON s.id = t.shop_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "q.member_id", "'AI 답변을 신고했어요'", "q.question", REASON, "NULL",
          "answer_report t JOIN question_history q ON q.id = t.question_history_id WHERE true"),
      new Source(MemberActivityKind.REPORT, "t.created_at", "t.member_id", "'학생을 차단했어요'",
          "coalesce(o.student_id || ' ' || o.name, '탈퇴한 학생')", "CASE WHEN t.anonymous THEN '익명으로 만난 학생이에요' END", "NULL",
          "community_block t LEFT JOIN member o ON o.id = t.blocked_member_id WHERE true"),
      new Source(MemberActivityKind.CREDIT, "t.created_at", "t.member_id",
          "CASE WHEN t.paid_amount + t.earned_amount < 0 THEN '크레딧을 썼어요' ELSE '크레딧을 받았어요' END", "t.type",
          "concat_ws(' · ', to_char(t.paid_amount + t.earned_amount, 'FMSG999,999,990') || '크레딧', '남은 크레딧 ' || t.balance, t.reason)", "NULL",
          "credit_history t WHERE true"),
      new Source(MemberActivityKind.PAYMENT, "t.paid_at", "t.member_id", "'결제했어요'", "to_char(t.amount, 'FM999,999,990') || '원'",
          "t.credit || '크레딧'", "NULL", "payment_order t WHERE t.paid_at IS NOT NULL"),
      new Source(MemberActivityKind.PAYMENT, "t.refunded_at", "t.member_id", "'결제를 환불받았어요'",
          "to_char(t.refund_amount, 'FM999,999,990') || '원'", "t.refund_credit || '크레딧'", "NULL",
          "payment_order t WHERE t.refunded_at IS NOT NULL"),
      new Source(MemberActivityKind.QUESTION, "t.created_at", "t.member_id", "'AI에 물었어요'", "t.question", "NULL", "NULL",
          "question_history t WHERE true"),
      new Source(MemberActivityKind.QUESTION, "t.rated_at", "q.member_id",
          "CASE t.rating WHEN 'LIKE' THEN 'AI 답변이 좋았어요' ELSE 'AI 답변이 아쉬웠어요' END", "q.question", "NULL", "NULL",
          "answer_feedback t JOIN question_history q ON q.id = t.question_history_id WHERE true"));

  private final JdbcClient jdbcClient;

  // from에는 조건을 이어 붙일 수 있게 늘 WHERE가 있다
  private record Source(MemberActivityKind kind, String at, String member, String action, String title, String detail, String content,
      String room, String from, String deletedAt, String targetId) {

    Source(MemberActivityKind kind, String at, String member, String action, String title, String detail, String content, String from) {
      this(kind, at, member, action, title, detail, content, "NULL", from);
    }

    Source(MemberActivityKind kind, String at, String member, String action, String title, String detail, String content, String room,
        String from) {
      this(kind, at, member, action, title, detail, content, room, from, "NULL", "NULL");
    }

    /** 학생이 지워도 남는 것. targetId는 남긴 사진과 파일을 찾는 id다 */
    Source deletable(String deletedAt, String targetId) {
      return new Source(kind, at, member, action, title, detail, content, room, from, deletedAt, targetId);
    }

    boolean isDeletable() {
      return !deletedAt.equals("NULL");
    }

    // 지운 것만 볼 때는 한 때가 아니라 지운 때로 좁히고 늘어놓는다
    private String time(boolean deletedOnly) {
      return deletedOnly ? deletedAt : at;
    }

    // 탈퇴한 학생이 남긴 것은 누가 했는지 알 수 없어 뺀다
    String matched(boolean ofMember, boolean deletedOnly) {
      return "FROM " + from + (deletedOnly ? " AND " + deletedAt + " IS NOT NULL" : "") + (ofMember ? " AND " + member + " = :memberId"
          : " AND " + member + " IS NOT NULL AND " + time(deletedOnly) + " > now() - make_interval(days => :days)");
    }

    String select(boolean ofMember, boolean deletedOnly) {
      return "(SELECT '%s' AS kind, %s AS at, %s AS member_id, %s AS action, %s AS title, %s AS detail, %s AS content, CAST(%s AS uuid) AS room_id,"
          .concat(" CAST(%s AS timestamptz) AS deleted_at, CASE WHEN CAST(%s AS timestamptz) IS NOT NULL THEN CAST(%s AS uuid) END AS target_id ")
          .formatted(kind, at, member, action, title, detail, content, room, deletedAt, deletedAt, targetId)
          + matched(ofMember, deletedOnly) + " ORDER BY " + time(deletedOnly) + " DESC LIMIT :needed)";
    }

    String count(boolean ofMember, boolean deletedOnly) {
      return "(SELECT count(*) " + matched(ofMember, deletedOnly) + ")";
    }
  }

  /** memberId가 null이면 모든 학생의 최근 활동, deletedOnly면 학생이 지운 것만 최근에 지운 것부터 준다 */
  public Page<MemberActivityResponse> find(UUID memberId, Collection<MemberActivityKind> kinds, boolean deletedOnly, Pageable pageable) {
    boolean ofMember = memberId != null;
    List<Source> sources = SOURCES.stream()
        .filter(source -> kinds.contains(source.kind()) && (!deletedOnly || source.isDeletable())).toList();
    if (sources.isEmpty()) {
      return Page.empty(pageable);
    }
    List<MemberActivityResponse> found = narrow(sources.stream().map(source -> source.select(ofMember, deletedOnly)).collect(Collectors.joining(" UNION ALL ",
            "SELECT t.*, m.student_id, m.name FROM (",
            ") t JOIN member m ON m.id = t.member_id ORDER BY " + (deletedOnly ? "t.deleted_at" : "t.at") + " DESC, t.kind, t.action, t.title LIMIT :limit OFFSET :offset")), memberId)
        .param("needed", pageable.getOffset() + pageable.getPageSize())
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toActivity(rs))
        .list();
    long total = narrow(sources.stream().map(source -> source.count(ofMember, deletedOnly)).collect(Collectors.joining(" + ", "SELECT ", "")), memberId)
        .query(Long.class)
        .single();
    return new PageImpl<>(found, pageable, total);
  }

  private JdbcClient.StatementSpec narrow(String sql, UUID memberId) {
    JdbcClient.StatementSpec statement = jdbcClient.sql(sql);
    return memberId == null ? statement.param("days", RECENT_DAYS) : statement.param("memberId", memberId);
  }

  private MemberActivityResponse toActivity(ResultSet rs) throws SQLException {
    MemberActivityKind kind = MemberActivityKind.valueOf(rs.getString("kind"));
    String title = rs.getString("title");
    Timestamp deletedAt = rs.getTimestamp("deleted_at");
    return new MemberActivityResponse(kind, rs.getTimestamp("at").toInstant(), rs.getObject("member_id", UUID.class), rs.getString("student_id"),
        rs.getString("name"), rs.getString("action"), kind == MemberActivityKind.CREDIT ? CreditHistoryType.valueOf(title).getLabel() : title,
        rs.getString("detail"), rs.getString("content"), rs.getObject("room_id", UUID.class),
        deletedAt == null ? null : deletedAt.toInstant(), rs.getObject("target_id", UUID.class), List.of());
  }
}
