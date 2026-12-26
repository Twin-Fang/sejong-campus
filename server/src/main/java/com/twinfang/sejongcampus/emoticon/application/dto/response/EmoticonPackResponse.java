package com.twinfang.sejongcampus.emoticon.application.dto.response;

import java.util.List;
import java.util.UUID;

/** receivable이 false면 내려간 묶음이라 새로 받을 수 없다. 이미 받은 학생은 계속 쓴다 */
public record EmoticonPackResponse(UUID id, String name, String summary, String maker, boolean defaultPack, boolean received,
    boolean receivable, List<EmoticonResponse> emoticons) {
}
