package com.twinfang.sejongcampus.emoticon.application.dto.response;

import java.util.UUID;

/** name은 화면 낭독기가 읽는 이름이다 */
public record EmoticonResponse(UUID id, String name, String url) {
}
