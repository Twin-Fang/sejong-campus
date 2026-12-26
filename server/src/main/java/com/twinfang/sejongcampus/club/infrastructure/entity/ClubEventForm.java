package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventFormRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventFormRequest.FeeRequest;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

/** 행사의 참석 신청서. feeAmount가 null이면 참가비를 받지 않고, feeReceipt가 참이면 송금 캡처를 받는다 */
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubEventForm {

  @Id
  private UUID eventId;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<RecruitQuestion> questions;

  private Integer feeAmount;

  private String feeBank;

  private String feeAccountNumber;

  private String feeAccountHolder;

  private Instant feeUntil;

  @Column(nullable = false)
  private boolean feeReceipt;

  private LocalDate feeRemindedOn;

  public ClubEventForm(UUID eventId, ClubEventFormRequest request) {
    this.eventId = eventId;
    this.questions = request.toQuestions();
    updateFee(request.fee());
  }

  /** 질문이 그대로면 id를 바꾸지 않아 낸 답과 계속 이어진다 */
  public void update(ClubEventFormRequest request) {
    if (!RecruitQuestion.isSame(request.toQuestions(), questions)) {
      this.questions = request.toQuestions();
    }
    updateFee(request.fee());
  }

  public boolean hasFee() {
    return feeAmount != null;
  }

  public void markFeeReminded(LocalDate today) {
    this.feeRemindedOn = today;
  }

  private void updateFee(FeeRequest fee) {
    this.feeAmount = fee == null ? null : fee.amount();
    this.feeBank = fee == null ? null : fee.bank().strip();
    this.feeAccountNumber = fee == null ? null : fee.accountNumber().strip();
    this.feeAccountHolder = fee == null ? null : fee.accountHolder().strip();
    this.feeUntil = fee == null ? null : fee.until();
    this.feeReceipt = fee != null && fee.receipt();
  }
}
