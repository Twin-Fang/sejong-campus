package com.twinfang.sejongcampus.member.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

/** photoId는 /api/files에 PROFILE_PHOTO로 올린 파일이다 */
public record PhotoRequest(@NotNull(message = "사진을 골라 주세요.") UUID photoId) {
}
