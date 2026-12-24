package com.twinfang.sejongcampus.chat.core;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import java.util.UUID;

/** 방에 들어올 회원과, 다른 참여자에게 이름을 보여 주는 방식 */
public record ChatEntrant(UUID memberId, AuthorDisplay display) {
}
