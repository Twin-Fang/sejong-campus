package com.twinfang.sejongcampus.coursereview.application.dto.request;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.coursereview.core.Attendance;
import com.twinfang.sejongcampus.coursereview.core.ExamStyle;
import com.twinfang.sejongcampus.coursereview.core.Grading;
import com.twinfang.sejongcampus.coursereview.core.Teamwork;
import com.twinfang.sejongcampus.coursereview.core.Workload;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.Optional;
import lombok.Getter;
import lombok.Setter;

// Optional인 항목은 요청에 없으면 null로 남고(그대로 둠), 값이 null이면 Optional.empty가 된다(지움).
// 이전 앱은 이 항목을 보내지 않는다. record로 바꾸면 둘을 구분할 수 없다
@Getter
@Setter
public class CourseReviewRequest {

  @NotBlank @Size(max = 20)
  private String courseNumber;
  @NotBlank(message = "교수님을 골라 주세요.") @Size(max = 50)
  private String instructor;
  @NotNull @Min(1) @Max(5)
  private Integer rating;
  @NotNull
  private Workload workload;
  @NotNull
  private ExamStyle exam;
  @NotBlank(message = "어떤 수업이었는지 적어 주세요.") @Size(max = 500, message = "500자 이하로 적어 주세요.")
  private String content;
  private Optional<Teamwork> teamwork;
  private Optional<Grading> grading;
  private Optional<Attendance> attendance;
  private Optional<Term> term;
}
