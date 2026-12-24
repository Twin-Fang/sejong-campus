package com.twinfang.sejongcampus.community.application.dto.response;

import java.util.UUID;

// writable은 보는 학생이 글을 쓸 수 있는지다. 신입생 게시판은 그해에 입학한 학번만 쓴다
public record BoardResponse(UUID id, String name, String description, boolean writable) {

}
