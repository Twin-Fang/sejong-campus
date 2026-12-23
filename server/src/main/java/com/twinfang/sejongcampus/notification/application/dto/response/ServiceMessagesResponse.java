package com.twinfang.sejongcampus.notification.application.dto.response;

import java.util.List;

// recipients는 지금 보내면 받을 학생 수다
public record ServiceMessagesResponse(int recipients, List<ServiceMessageResponse> messages) {
}
