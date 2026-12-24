package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.BoardSpace;
import java.util.UUID;

public record AdminBoardResponse(UUID id, String name, String description, boolean hidden, int postCount, BoardSpace space, String topic) {
}
