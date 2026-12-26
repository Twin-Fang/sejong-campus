package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;

/**
 * 피드 글, 댓글, 스토리가 보이는 규칙. 목록, 상세, 사진, 좋아요, 프로필, 알림이 모두 이것을 쓴다.
 * SQL에 :viewerId가 있어야 하고 별칭은 글이 p, 댓글이 c, 스토리가 s, 그것을 올린 회원이 m, 단체가 a다. m과 a는 FeedAuthorSql.join으로 잇는다
 */
public final class FeedVisibility {

  /** 나이거나, 정지되지 않았고 서로 차단하지 않은 학생 */
  static final String MEMBER = "(m.id = :viewerId OR (" + FriendRepository.REACHABLE + "))";
  /** 볼 수 있는 학생이나 단체가 올린 것 */
  static final String AUTHOR = "(" + MEMBER + " OR " + OfficialSql.VISIBLE + ")";
  static final String POST = "(" + shown("p") + " AND " + inAudience("p") + ")";
  static final String STORY = "(s.created_at > now() - INTERVAL '24 hours' AND " + shown("s") + " AND " + inAudience("s") + ")";
  /** 글을 볼 수 있는지는 따로 확인한다 */
  static final String COMMENT = "(" + shown("c") + ")";

  private FeedVisibility() {
  }

  private static String shown(String alias) {
    return "%1$s.deleted_at IS NULL AND NOT %1$s.hidden AND ".formatted(alias) + AUTHOR;
  }

  private static String inAudience(String alias) {
    return """
        (%1$s.audience = 'ALL' OR %1$s.member_id = :viewerId OR EXISTS (SELECT 1 FROM friendship f WHERE f.status = 'ACCEPTED'
          AND ((f.requester_id = :viewerId AND f.addressee_id = %1$s.member_id) OR (f.addressee_id = :viewerId AND f.requester_id = %1$s.member_id))))
        """.formatted(alias);
  }
}
