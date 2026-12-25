package com.twinfang.sejongcampus.community.infrastructure.repository;

// 학생에게 보이는 글과 댓글의 조건. SQL에 :viewerId가 있어야 하고 별칭은 글이 p, 댓글이 c나 r이다
public final class CommunityVisibility {

  public static final String POST = """
      (p.deleted_at IS NULL AND NOT p.hidden
        AND EXISTS (SELECT 1 FROM community_board visible_board WHERE visible_board.id = p.board_id AND NOT visible_board.hidden)
        AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :viewerId
          AND k.blocked_member_id = p.member_id AND k.anonymous = (p.author_display = 'ANONYMOUS')))""";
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
