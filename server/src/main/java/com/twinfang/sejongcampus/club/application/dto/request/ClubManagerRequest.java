package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** role은 화면에 보이는 직책이다. 비우면 권한이 그대로일 때는 두고, 바뀔 때는 권한 이름으로 적는다 */
public record ClubManagerRequest(@NotNull(message = "권한을 골라 주세요.") ClubGrade grade,
    @Size(max = 20, message = "직책을 20자까지 적어 주세요.") String role) {
}
