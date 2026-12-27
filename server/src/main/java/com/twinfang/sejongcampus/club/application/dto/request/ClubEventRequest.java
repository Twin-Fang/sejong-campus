package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;

/** answerUntil이 null이면 시작할 때까지 답을 받는다. 답을 받지 않으면 answerUntil과 form은 버린다. form이 있으면 신청서로 참석을 받는다 */
public record ClubEventRequest(
    @NotBlank(message = "행사 이름을 적어 주세요.") @Size(max = 60, message = "행사 이름은 60자까지 쓸 수 있어요.") String name,
    @Size(max = 100, message = "장소는 100자까지 쓸 수 있어요.") String place,
    @NotNull(message = "시작하는 시간을 골라 주세요.") Instant startsAt,
    Instant endsAt,
    @Size(max = 1000, message = "설명은 1,000자까지 쓸 수 있어요.") String description,
    @NotNull(message = "참석 여부를 물어볼지 골라 주세요.") Boolean answerable,
    Instant answerUntil,
    @Valid ClubEventFormRequest form) {

  public ClubEventRequest {
    place = blankToNull(place);
    description = blankToNull(description);
    answerUntil = Boolean.TRUE.equals(answerable) ? answerUntil : null;
    form = Boolean.TRUE.equals(answerable) ? form : null;
  }

  @AssertTrue(message = "끝나는 시간을 시작하는 시간보다 늦게 골라 주세요.")
  public boolean isOrdered() {
    return startsAt == null || endsAt == null || endsAt.isAfter(startsAt);
  }

  @AssertTrue(message = "답을 받는 마감은 시작하기 전으로 골라 주세요.")
  public boolean isAnswerableBeforeStart() {
    return startsAt == null || answerUntil == null || !answerUntil.isAfter(startsAt);
  }

  private static String blankToNull(String text) {
    return text == null || text.isBlank() ? null : text;
  }
}
