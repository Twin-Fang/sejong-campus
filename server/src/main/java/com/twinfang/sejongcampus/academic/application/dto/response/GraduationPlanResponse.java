package com.twinfang.sejongcampus.academic.application.dto.response;

import com.twinfang.sejongcampus.academic.core.GraduationPlan;
import com.twinfang.sejongcampus.academic.core.GraduationPlan.Step;
import java.util.List;

public record GraduationPlanResponse(String headline, List<Step> steps) {

  public static GraduationPlanResponse from(GraduationPlan plan) {
    return new GraduationPlanResponse(plan.headline(), plan.steps());
  }
}
