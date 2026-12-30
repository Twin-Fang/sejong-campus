package com.twinfang.sejongcampus.study.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 관리자가 기록을 지우거나 순위에서 빼는 까닭. 관리 기록에 남는다 */
public record StudyReasonRequest(@NotBlank(message = "까닭을 적어 주세요.") @Size(max = 100, message = "까닭은 100자까지 적을 수 있어요.") String reason) {
}
