package com.twinfang.sejongcampus.timetable.application.dto.request;

import com.twinfang.sejongcampus.timetable.core.WizardCondition;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

// required는 꼭 넣을 과목, optional은 학점이 남으면 앞에서부터 넣을 과목의 학수번호다
public record WizardRequest(int year, @NotNull String termCode, @NotNull @Size(max = 12) List<@NotNull String> required,
    @NotNull @Size(max = 30) List<@NotNull String> optional, @NotNull @Valid WizardCondition condition) {
}
