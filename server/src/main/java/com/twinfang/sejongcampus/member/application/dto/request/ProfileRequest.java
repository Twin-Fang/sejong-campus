package com.twinfang.sejongcampus.member.application.dto.request;

import com.twinfang.sejongcampus.member.core.Departments;
import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.util.Map;
import java.util.Optional;
import lombok.Getter;
import lombok.Setter;

// 요청에 없는 필드는 setter가 불리지 않아 null로 남고(그대로 둠), 값이 null이면 Optional.empty가 된다(지움).
// record로 바꾸면 둘을 구분할 수 없다
@Getter
@Setter
public class ProfileRequest {

  private static final Map<String, Integer> MAX_SCORES = Map.of("토익", 990, "토플", 120, "텝스", 600);

  private Optional<@DecimalMin("0") @DecimalMax("4.5") @Digits(integer = 1, fraction = 2, message = "소수점 둘째 자리까지 적어 주세요.") BigDecimal> gpa;
  private Optional<@Valid Language> language;
  private Optional<@Valid SecondMajor> secondMajor;
  private Optional<@Size(max = 100, message = "하고 싶은 일은 100자까지 적을 수 있어요.") String> careerGoal;

  // 시험과 만점은 web/lib/profileFields.ts, 앱의 profile.dart와 같아야 한다. 빈 값은 Language가 따로 알린다
  @AssertTrue(message = "시험과 점수를 확인해 주세요.")
  public boolean isLanguageScoreInRange() {
    if (language == null || language.isEmpty() || language.get().test() == null || language.get().score() == null) {
      return true;
    }
    BigDecimal score = language.get().score();
    Integer maxScore = MAX_SCORES.get(language.get().test());
    return maxScore != null && score.compareTo(BigDecimal.valueOf(maxScore)) <= 0 && score.stripTrailingZeros().scale() <= 0;
  }

  // 빈 값은 SecondMajor가 따로 알린다
  @AssertTrue(message = "목록에서 학과를 골라 주세요.")
  public boolean isSecondMajorDepartmentListed() {
    if (secondMajor == null || secondMajor.isEmpty()) {
      return true;
    }
    String department = secondMajor.get().department();
    return department == null || department.isBlank() || Departments.contains(department);
  }
}
