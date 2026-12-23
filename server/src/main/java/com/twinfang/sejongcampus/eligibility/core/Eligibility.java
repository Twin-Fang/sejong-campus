package com.twinfang.sejongcampus.eligibility.core;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ConditionType;
import java.util.List;

// 조건이 하나도 없으면 verdict가 null이다
public record Eligibility(Verdict verdict, List<Program> programs) {

  public record Program(String program, Verdict verdict, List<Condition> conditions) {
  }

  // basis는 무엇과 견줬는지다. 견줄 회원 값이 없으면 null이고, 화면은 그때 입력을 권한다
  public record Condition(ConditionType type, String text, String evidence, ConditionResult result, String basis) {
  }
}
