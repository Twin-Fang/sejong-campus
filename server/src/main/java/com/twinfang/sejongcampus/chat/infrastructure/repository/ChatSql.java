package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatShareResponse;
import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;

final class ChatSql {

  /**
   * me가 p를 차단했는지. 커뮤니티의 차단을 그대로 쓴다. 익명 글에서 한 차단은 익명으로 들어온 방에만 적용해,
   * 이름을 보인 사람이 그 익명 글을 썼다는 것이 드러나지 않게 한다
   */
  static final String BLOCKED = """
      EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = me.member_id
        AND k.blocked_member_id = p.member_id AND k.anonymous = (p.author_display = 'ANONYMOUS'))""";

  /** p가 익명으로 들어왔으면 캐릭터와 사진을 주지 않는다 */
  static final String AVATAR = """
      CASE WHEN p.author_display <> 'ANONYMOUS' THEN m.avatar END AS avatar,
      CASE WHEN p.author_display <> 'ANONYMOUS' THEN m.photo_url END AS photo_url""";

  private static final String WITHDRAWN = "탈퇴한 학생";

  private ChatSql() {
  }

  /** 아직 id만 있다. shared_type, shared_id를 함께 읽어야 한다 */
  static AdminChatShareResponse adminShare(ResultSet rs) throws SQLException {
    String type = rs.getString("shared_type");
    return type == null ? null : AdminChatShareResponse.ofId(ChatShareType.valueOf(type), rs.getObject("shared_id", UUID.class));
  }

  static Avatar avatar(ResultSet rs) throws SQLException {
    String avatar = rs.getString("avatar");
    return avatar == null ? null : Avatar.valueOf(avatar);
  }

  static String photoUrl(ResultSet rs) throws SQLException {
    return rs.getString("photo_url");
  }

  // author_display, student_id, major, member_name을 함께 읽어야 한다
  static String label(ResultSet rs) throws SQLException {
    String display = rs.getString("author_display");
    return display == null ? WITHDRAWN
        : AuthorDisplay.valueOf(display).label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), null);
  }
}
