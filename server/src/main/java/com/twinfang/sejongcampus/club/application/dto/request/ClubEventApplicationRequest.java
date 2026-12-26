package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.application.dto.request.RecruitApplicationRequest.Answer;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 답은 모집 지원서와 같은 꼴이고 사진의 답은 파일의 id다. receiptId가 null이면 송금 캡처를 아직 올리지 않은 것이다 */
public record ClubEventApplicationRequest(
    @NotNull(message = "질문에 답해 주세요.") @Size(max = 10, message = "질문은 10개까지예요.") List<@NotNull @Valid Answer> answers,
    UUID receiptId) {

  public List<RecruitAnswer> toAnswers() {
    return new RecruitApplicationRequest(answers).toAnswers();
  }
}
