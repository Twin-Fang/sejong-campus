package com.twinfang.sejongcampus.meet.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDateTime;
import java.util.List;

/** 내가 되는 칸 전부. 되는 시간이 없으면 빈 목록을 보낸다. 가장 큰 표는 14일 동안 하루 48칸이다 */
public record MeetSlotsRequest(@NotNull @Size(max = 672) List<@NotNull LocalDateTime> slots) {
}
