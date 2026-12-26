package com.twinfang.sejongcampus.emoticon.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

/** 맨 앞 그림이 대표 그림이다. original과 keepable은 신청할 때마다 받는 동의다 */
public record EmoticonPackRequest(
    @NotBlank(message = "이모티콘 이름을 적어 주세요.") @Size(max = 20, message = "이모티콘 이름은 20자까지 쓸 수 있어요.") String name,
    @NotBlank(message = "소개를 적어 주세요.") @Size(max = 100, message = "소개는 100자까지 쓸 수 있어요.") String summary,
    @NotBlank(message = "만든 사람을 적어 주세요.") @Size(max = 30, message = "만든 사람은 30자까지 쓸 수 있어요.") String maker,
    @NotNull @Size(min = 8, max = 24, message = "그림은 8개부터 24개까지 넣을 수 있어요.") List<@Valid @NotNull EmoticonItem> emoticons,
    @AssertTrue(message = "직접 만든 그림인지 확인해 주세요.") boolean original,
    @AssertTrue(message = "내려도 이미 받은 학생은 계속 쓴다는 것에 동의해 주세요.") boolean keepable) {
}
