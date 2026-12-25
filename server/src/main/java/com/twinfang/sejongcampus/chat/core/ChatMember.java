package com.twinfang.sejongcampus.chat.core;

import java.util.UUID;

/** 단체 방에 들어온 적이 있는 회원 */
public record ChatMember(UUID memberId, boolean left) {
}
