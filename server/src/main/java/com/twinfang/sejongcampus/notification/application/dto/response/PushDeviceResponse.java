package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.notification.core.DevicePlatform;
import java.time.Instant;
import java.util.UUID;

/** updatedAt은 앱을 켤 때마다 바뀐다. 토큰은 내려주지 않는다 */
public record PushDeviceResponse(UUID id, DevicePlatform platform, Instant createdAt, Instant updatedAt) {
}
