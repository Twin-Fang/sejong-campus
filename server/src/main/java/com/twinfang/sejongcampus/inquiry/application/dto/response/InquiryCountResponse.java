package com.twinfang.sejongcampus.inquiry.application.dto.response;

import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;

/** 아직 처리하지 않은 문의의 종류와 상태별 건수. 없는 조합은 빠진다 */
public record InquiryCountResponse(InquiryType type, InquiryStatus status, long count) {
}
