package com.twinfang.sejongcampus.auth.application.dto.request;

import com.twinfang.sejongcampus.member.application.dto.request.ProfileRequest;
import com.twinfang.sejongcampus.member.core.Interest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

// inviteCode는 이미 나간 앱이 보내지 않고, 틀려도 가입은 된다
public record SignupRequest(
    @NotBlank String ticket, boolean agreed, List<@NotNull Interest> interests, @Size(max = 100) String careerGoal,
    @Valid ProfileRequest profile, String inviteCode) {
}
