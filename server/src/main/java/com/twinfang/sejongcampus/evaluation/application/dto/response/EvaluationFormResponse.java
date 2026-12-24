package com.twinfang.sejongcampus.evaluation.application.dto.response;

import com.twinfang.sejongcampus.evaluation.core.SurveyForm;
import java.util.List;

// 아직 하지 않은 강의평가의 문항. reviewed는 이 과목에 내가 쓴 강의평이 있어 초안을 만들 수 있다는 뜻이다
public record EvaluationFormResponse(List<SurveyForm> surveys, boolean reviewed) {
}
