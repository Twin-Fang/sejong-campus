package com.twinfang.sejongcampus.inquiry.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryRequest;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Version;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Inquiry extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private InquiryType type;

  @Column(nullable = false, updatable = false)
  private String content;

  @Column(updatable = false)
  private String client;

  @Column(updatable = false)
  private String device;

  @Column(updatable = false)
  private String screen;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private InquiryStatus status = InquiryStatus.OPEN;

  private String answer;

  private Instant answeredAt;

  private String answeredBy;

  private Instant handledAt;

  private String handledBy;

  // 관리자가 본 뒤에 다른 관리자가 처리했으면 덮어쓰지 않게 한다
  @Version
  private long version;

  public Inquiry(UUID memberId, InquiryRequest request) {
    this.memberId = memberId;
    this.type = request.type();
    this.content = request.content();
    if (request.environment() != null) {
      this.client = request.environment().client();
      this.device = request.environment().device();
      this.screen = request.environment().screen();
    }
  }

  public void changeStatus(InquiryStatus status, String adminName) {
    this.status = status;
    this.handledAt = Instant.now();
    this.handledBy = adminName;
  }

  public void answer(String answer, String adminName) {
    changeStatus(InquiryStatus.DONE, adminName);
    this.answer = answer;
    this.answeredAt = handledAt;
    this.answeredBy = adminName;
  }
}
