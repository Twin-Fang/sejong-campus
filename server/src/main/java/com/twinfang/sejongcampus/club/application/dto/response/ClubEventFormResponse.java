package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventForm;
import java.time.Instant;
import java.util.List;

/** 참석 신청서. fee가 null이면 참가비를 받지 않는다 */
public record ClubEventFormResponse(List<RecruitQuestion> questions, Fee fee) {

  public record Fee(int amount, String bank, String accountNumber, String accountHolder, Instant until, boolean receipt) {
  }

  public static ClubEventFormResponse of(ClubEventForm form) {
    return new ClubEventFormResponse(form.getQuestions(), form.hasFee() ? new Fee(form.getFeeAmount(), form.getFeeBank(),
        form.getFeeAccountNumber(), form.getFeeAccountHolder(), form.getFeeUntil(), form.isFeeReceipt()) : null);
  }
}
