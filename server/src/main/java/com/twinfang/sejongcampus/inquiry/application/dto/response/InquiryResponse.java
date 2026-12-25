package com.twinfang.sejongcampus.inquiry.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import com.twinfang.sejongcampus.inquiry.infrastructure.entity.Inquiry;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 학생이 보는 내 문의. 누가 답했는지는 주지 않는다 */
public record InquiryResponse(UUID id, InquiryType type, String content, InquiryStatus status, List<FileResponse> images,
    String answer, Instant answeredAt, Instant createdAt) {

  public static InquiryResponse of(Inquiry inquiry, List<FileResponse> images) {
    return new InquiryResponse(inquiry.getId(), inquiry.getType(), inquiry.getContent(), inquiry.getStatus(), images,
        inquiry.getAnswer(), inquiry.getAnsweredAt(), inquiry.getCreatedAt());
  }
}
