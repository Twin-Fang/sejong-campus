package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient.Outcome;
import java.util.UUID;

public record DeviceDeliveryResponse(UUID deviceId, Outcome outcome) {
}
