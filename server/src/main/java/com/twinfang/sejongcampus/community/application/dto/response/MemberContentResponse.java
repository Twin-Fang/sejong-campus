package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import java.time.Instant;
import java.util.UUID;

// 관리자가 보는 한 회원의 글이나 댓글. 댓글이면 title은 댓글이 달린 글의 제목이다
public record MemberContentResponse(CommunityTarget target, UUID id, String boardName, String title, String content,
    boolean hidden, Instant createdAt, AuthorDisplay display) {

}
