package com.twinfang.sejongcampus.member.core;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;

// 회원이 꾸민 앱 홈. 코드의 뜻은 앱이 정하고 서버는 고른 순서대로 저장만 한다
public record HomeLayout(
    @NotNull @Size(min = 1, max = 5, message = "주제는 1개부터 5개까지 고를 수 있어요.") List<@NotNull @Pattern(regexp = CODE) String> topics,
    @NotNull @Size(max = 20) List<@NotNull @Pattern(regexp = CODE) String> sections,
    @NotNull @Size(max = 20) List<@NotNull @Pattern(regexp = CODE) String> hiddenSections,
    @NotNull @Size(min = 1, max = 6, message = "바로가기는 1개부터 6개까지 고를 수 있어요.") List<@NotNull @Pattern(regexp = CODE) String> shortcuts) {

  private static final String CODE = "[A-Za-z]{1,30}";
}
