package com.twinfang.sejongcampus.timetable.application.dto.request;

import com.twinfang.sejongcampus.timetable.core.WizardCondition;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

// condition은 지금 골라 둔 조건이다. 글에 적힌 것만 바꾼다. price는 화면에서 안내한 가격이고, 먼저 설치한 앱은 보내지 않는다
public record WizardConditionRequest(int year, @NotNull String termCode,
    @NotBlank(message = "원하는 것을 적어 주세요.") @Size(max = 300, message = "300자까지 적을 수 있어요.") String text,
    @NotNull @Valid WizardCondition condition, Integer price) {
}
