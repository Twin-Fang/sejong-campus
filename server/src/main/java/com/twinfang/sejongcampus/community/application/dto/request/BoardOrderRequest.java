package com.twinfang.sejongcampus.community.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.List;
import java.util.UUID;

// 모든 게시판을 보일 순서대로 담는다
public record BoardOrderRequest(@NotNull List<@NotNull UUID> boardIds) {
}
