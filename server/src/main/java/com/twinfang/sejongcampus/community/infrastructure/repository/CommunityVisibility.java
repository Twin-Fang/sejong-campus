package com.twinfang.sejongcampus.community.infrastructure.repository;

// 학생에게 보이는 글과 댓글의 조건. 같은 분반에게만 보이는 모집 글은 글쓴이, 참여한 학생, 학교에서 받은 이번 학기 수강 내역에 그 분반이 있는 학생에게만 보인다.
// SQL에 :viewerId가 있어야 하고 별칭은 글이 p, 댓글이 c나 r이다
public final class CommunityVisibility {

  public static final String POST = """
      (p.deleted_at IS NULL AND NOT p.hidden
        AND EXISTS (SELECT 1 FROM community_board visible_board WHERE visible_board.id = p.board_id AND NOT visible_board.hidden)
        AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :viewerId
          AND k.blocked_member_id = p.member_id AND k.anonymous = (p.author_display = 'ANONYMOUS'))
        AND NOT EXISTS (SELECT 1 FROM gathering v WHERE v.post_id = p.id AND v.section_only AND p.member_id <> :viewerId
          AND NOT EXISTS (SELECT 1 FROM gathering_participant w WHERE w.post_id = v.post_id AND w.member_id = :viewerId)
          AND NOT EXISTS (SELECT 1 FROM academic_record r WHERE r.member_id = :viewerId
            AND r.data -> 'currentTerm' ->> 'year' = v.course_year::text AND r.data -> 'currentTerm' ->> 'code' = v.course_term
            AND r.data -> 'currentCourses' @> jsonb_build_array(jsonb_build_object('courseNumber', v.course_number, 'section', v.section)))))""";
  public static final String COMMENT = """
      (c.deleted_at IS NULL AND NOT c.hidden
        AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :viewerId
          AND k.blocked_member_id = c.member_id AND k.anonymous = (c.author_display = 'ANONYMOUS')))""";
  static final String REPLY = """
      (r.deleted_at IS NULL AND NOT r.hidden
        AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :viewerId
          AND k.blocked_member_id = r.member_id AND k.anonymous = (r.author_display = 'ANONYMOUS')))""";

  private CommunityVisibility() {
  }
}
