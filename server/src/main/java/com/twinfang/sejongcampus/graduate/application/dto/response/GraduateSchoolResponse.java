package com.twinfang.sejongcampus.graduate.application.dto.response;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ApplyDate;
import com.twinfang.sejongcampus.graduate.core.GraduateSchoolResult;
import com.twinfang.sejongcampus.graduate.core.RecruitmentState;
import com.twinfang.sejongcampus.graduate.infrastructure.entity.GraduateSchool;
import java.time.Instant;
import java.util.List;

// 응답 모양은 web/lib/api.ts의 GraduateSchool과 같다. 아직 읽지 못한 대학원은 이름만 있고 나머지가 비어 있다
public record GraduateSchoolResponse(String name, String introduction, List<String> departments, String introductionUrl,
    String admissionUrl, List<RecruitmentResponse> recruitments, Instant checkedAt) {

  public record RecruitmentResponse(String name, RecruitmentState state, String applyStart, String applyEnd,
      String applyEndTime, String examDate, String resultDate) {

    private static RecruitmentResponse from(GraduateSchoolResult.Recruitment recruitment) {
      ApplyDate end = recruitment.applyEnd();
      return new RecruitmentResponse(recruitment.name(), RecruitmentState.of(recruitment), dateOf(recruitment.applyStart()),
          dateOf(end), end == null ? null : end.time(), dateOf(recruitment.examDate()), dateOf(recruitment.resultDate()));
    }

    private static String dateOf(ApplyDate date) {
      return date == null ? null : date.date();
    }
  }

  public static GraduateSchoolResponse of(String name, GraduateSchool school) {
    if (school == null) {
      return new GraduateSchoolResponse(name, null, List.of(), null, null, List.of(), null);
    }
    GraduateSchoolResult result = school.getResult();
    return new GraduateSchoolResponse(name, result.introduction(), result.departments(), result.introductionUrl(),
        result.admissionUrl(), result.recruitments().stream().map(RecruitmentResponse::from).toList(), school.getCheckedAt());
  }
}
