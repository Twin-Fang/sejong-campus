package com.twinfang.sejongcampus.groupchat.application.dto.response;

import java.util.UUID;

/** 이번 학기에 듣는 과목 하나의 채팅방. roomId는 내가 들어가 있을 때만 있다. 들어가기 전에는 누가 있는지 알리지 않고 인원만 준다 */
public record CourseChatResponse(String courseNumber, String section, String name, int memberCount, UUID roomId) {
}
