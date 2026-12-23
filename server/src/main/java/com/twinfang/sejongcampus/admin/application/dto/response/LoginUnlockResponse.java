package com.twinfang.sejongcampus.admin.application.dto.response;

// unlocked가 false면 오늘 틀린 기록이 없던 학번이다
public record LoginUnlockResponse(boolean unlocked) {
}
