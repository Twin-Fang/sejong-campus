package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.BoardSpace;
import java.util.UUID;

// writable은 보는 학생이 글을 쓸 수 있는지다. 새내기 게시판은 그해에 입학한 학번만 쓴다. space와 topic은 공간에 넣지 않은 게시판이면 null이다
public record BoardResponse(UUID id, String name, String description, boolean writable, BoardSpace space, String topic) {

}
