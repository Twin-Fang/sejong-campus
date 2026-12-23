package com.twinfang.sejongcampus.timetable.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

// 시간표를 통째로 바꾼다. year와 termCode는 만들 때만 쓴다
public record TimetableRequest(
    int year, @NotNull String termCode,
    @NotBlank(message = "시간표 이름을 적어 주세요.") @Size(max = 20, message = "시간표 이름은 20자까지 쓸 수 있어요.") String name,
    @NotNull @Size(max = 30) List<@NotNull String> lectureKeys) {
}
