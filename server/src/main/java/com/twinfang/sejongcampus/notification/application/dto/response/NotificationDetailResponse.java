package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.util.List;

public record NotificationDetailResponse(NotificationResponse notification, List<NoticeSummaryResponse> notices) {
}
