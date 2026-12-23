package com.twinfang.sejongcampus.member.application.dto.request;

import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import java.math.BigDecimal;
import java.util.Optional;
import lombok.Getter;
import lombok.Setter;

// 요청에 없는 필드는 setter가 불리지 않아 null로 남고(그대로 둠), 값이 null이면 Optional.empty가 된다(지움).
// record로 바꾸면 둘을 구분할 수 없다
@Getter
@Setter
public class ProfileRequest {

  private Optional<@DecimalMin("0") @DecimalMax("4.5") BigDecimal> gpa;
  private Optional<@Valid Language> language;
  private Optional<@Valid SecondMajor> secondMajor;
}
