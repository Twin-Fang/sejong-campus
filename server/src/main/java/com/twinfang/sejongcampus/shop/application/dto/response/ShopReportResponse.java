package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import java.time.Instant;
import java.util.UUID;

/** reviewId가 있으면 한 줄 평의 신고이고 reason은 커뮤니티의 ReportReason이다. 없으면 가게 정보의 신고이고 reason은 ShopReportReason이다 */
public record ShopReportResponse(UUID id, UUID shopId, String shopName, UUID reviewId, String content, String reason, String detail, Reporter reporter,
    Instant createdAt, Instant handledAt, String handledBy) {
}
