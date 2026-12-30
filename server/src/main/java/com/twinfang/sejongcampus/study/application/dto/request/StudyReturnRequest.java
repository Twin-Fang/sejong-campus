package com.twinfang.sejongcampus.study.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;

/** 10초 안에 돌아왔다. leaveNo는 나갈 때 보낸 번호다 */
public record StudyReturnRequest(@NotNull @PositiveOrZero Long leaveNo) {
}
