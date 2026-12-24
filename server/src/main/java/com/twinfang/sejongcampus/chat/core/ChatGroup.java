package com.twinfang.sejongcampus.chat.core;

import java.util.UUID;

/** 대상 하나의 단체 방. joined는 묻는 회원이 지금 들어와 있는지다 */
public record ChatGroup(UUID targetId, UUID roomId, int memberCount, boolean joined) {
}
