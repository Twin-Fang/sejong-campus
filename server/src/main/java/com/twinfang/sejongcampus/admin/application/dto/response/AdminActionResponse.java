package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.Instant;

// 배포하는 동안에는 다른 버전의 서버가 남긴 종류도 있어서, type을 AdminActionType으로 바꾸지 않고 적힌 대로 준다
public record AdminActionResponse(long id, String adminName, String type, String studentId, String detail,
    Instant createdAt) {
}
