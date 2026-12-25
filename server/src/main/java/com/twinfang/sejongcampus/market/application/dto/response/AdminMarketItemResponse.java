package com.twinfang.sejongcampus.market.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 관리자가 보는 글. memberId, studentId, name, major는 글쓴이고, item의 author는 학생에게 보이는 이름이다. openReportCount는 처리 전인 신고의 수다. deletedAt은 학생이 지웠을 때만 있다 */
public record AdminMarketItemResponse(MarketItemSummaryResponse item, boolean hidden, UUID memberId, String studentId, String name,
    String major, int reportCount, int openReportCount, Instant deletedAt) {
}
