package com.twinfang.sejongcampus.study.application.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;

/** 앱을 나갔다. leaveNo는 나갈 때마다 커지는 번호이고 secondsAgo는 나간 지 몇 초인지다. 30일을 넘는 값은 받지 않는다 */
public record StudyLeaveRequest(@NotNull @PositiveOrZero Long leaveNo, @NotNull @PositiveOrZero @Max(2_592_000) Long secondsAgo) {
}
