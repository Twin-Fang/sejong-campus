package com.twinfang.sejongcampus.notification.application.dto.response;

import java.util.List;

public record MemberPushResponse(List<PushDeviceResponse> devices, NotificationSettingResponse settings,
    List<NotificationSampleResponse> samples) {
}
