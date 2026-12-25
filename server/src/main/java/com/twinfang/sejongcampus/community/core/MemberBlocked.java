package com.twinfang.sejongcampus.community.core;

import java.util.UUID;

/** 다른 학생을 차단했다. 차단과 같은 트랜잭션에서 @EventListener로 받는다. display는 차단할 때 상대가 보이던 방식이다 */
public record MemberBlocked(UUID memberId, UUID blockedMemberId, AuthorDisplay display) {
}
