package com.twinfang.sejongcampus.inquiry.application.dto.response;

import com.twinfang.sejongcampus.inquiry.infrastructure.entity.Inquiry;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.time.Instant;
import java.util.UUID;

public record AdminInquiryResponse(InquiryResponse inquiry, Sender sender, String client, String device, String screen,
    String answeredBy, Instant handledAt, String handledBy, long version) {

  public record Sender(UUID memberId, String studentId, String name, String major) {
  }

  public static AdminInquiryResponse of(Inquiry inquiry, InquiryResponse response, Member member) {
    return new AdminInquiryResponse(response, new Sender(member.getId(), member.getStudentId(), member.getName(), member.getMajor()),
        inquiry.getClient(), inquiry.getDevice(), inquiry.getScreen(), inquiry.getAnsweredBy(), inquiry.getHandledAt(),
        inquiry.getHandledBy(), inquiry.getVersion());
  }
}
