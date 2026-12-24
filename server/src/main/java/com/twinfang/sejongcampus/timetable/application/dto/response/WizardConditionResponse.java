package com.twinfang.sejongcampus.timetable.application.dto.response;

import com.twinfang.sejongcampus.credit.core.CreditStatus;
import com.twinfang.sejongcampus.timetable.core.WizardCondition;
import java.util.List;

// add와 remove는 글에서 넣거나 빼 달라고 한 과목이고, unsupported는 학교 자료로 알 수 없어 지키지 못하는 말이다
public record WizardConditionResponse(WizardCondition condition, List<WizardResponse.Course> add, List<String> remove,
    List<String> unsupported, CreditStatus credit) {
}
