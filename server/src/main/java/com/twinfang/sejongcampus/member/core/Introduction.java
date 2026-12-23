package com.twinfang.sejongcampus.member.core;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

// 회원이 직접 꾸미는 프로필. 넣지 않은 링크는 null이고, published가 true일 때만 다른 학생에게 보인다
public record Introduction(
    @NotNull @Size(max = 60, message = "한 줄 소개는 60자까지 적을 수 있어요.") String headline,
    @NotNull @Size(max = 500, message = "자기소개는 500자까지 적을 수 있어요.") String about,
    @Pattern(regexp = "https://github\\.com/[A-Za-z0-9-]{1,39}", message = "GitHub 주소를 확인해 주세요.") String github,
    @Pattern(regexp = "https://www\\.instagram\\.com/[A-Za-z0-9._]{1,30}", message = "Instagram 주소를 확인해 주세요.") String instagram,
    @Pattern(regexp = "https://www\\.linkedin\\.com/in/[^\\s/?#]{1,200}", message = "LinkedIn 주소를 확인해 주세요.") String linkedin,
    @Pattern(regexp = "https://[^\\s/?#@]+\\.[^\\s/?#@]+([/?#]\\S*)?", message = "웹사이트 주소를 확인해 주세요.")
    @Size(max = 300, message = "웹사이트 주소는 300자까지 적을 수 있어요.") String website,
    boolean published) {
}
