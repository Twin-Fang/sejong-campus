package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.application.service.ClubTimes;
import com.twinfang.sejongcampus.club.core.InterviewWindow;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.stream.Stream;

/** 면접 시간 열기. 날마다 시작부터 끝까지를 minutes로 나눈다 */
public record RecruitInterviewRequest(
    @NotEmpty(message = "면접하는 날을 골라 주세요.") @Size(max = 14, message = "면접하는 날은 14일까지 고를 수 있어요.")
    List<@NotNull(message = "면접하는 날을 골라 주세요.") @Valid InterviewWindow> windows,
    @NotNull(message = "한 번에 걸리는 시간을 골라 주세요.") @Min(value = 5, message = "면접은 5분부터 180분까지 고를 수 있어요.")
    @Max(value = 180, message = "면접은 5분부터 180분까지 고를 수 있어요.") Integer minutes,
    @NotNull(message = "같은 시간에 보는 인원을 골라 주세요.") @Min(value = 1, message = "인원은 1명부터 20명까지 고를 수 있어요.")
    @Max(value = 20, message = "인원은 1명부터 20명까지 고를 수 있어요.") Integer capacity,
    @NotBlank(message = "장소나 온라인 회의 링크를 적어 주세요.") @Size(max = 300, message = "장소는 300자까지 쓸 수 있어요.") String place,
    @NotNull(message = "언제까지 답을 받을지 골라 주세요.") Instant answerUntil) {

  private static final int MAX_SLOTS = 200;

  public static List<Instant> slotsOf(List<InterviewWindow> windows, int minutes) {
    return windows.stream().flatMap(window -> {
      Instant start = window.day().atTime(window.startsTime()).atZone(ClubTimes.SEOUL).toInstant();
      long count = Duration.between(window.startsTime(), window.endsTime()).toMinutes() / minutes;
      return Stream.iterate(start, it -> it.plus(Duration.ofMinutes(minutes))).limit(Math.max(count, 0));
    }).distinct().sorted().toList();
  }

  @AssertTrue(message = "끝나는 시간은 시작하는 시간보다 면접 한 번만큼은 뒤여야 해요.")
  public boolean isLongEnough() {
    return !isFilled() || windows.stream().noneMatch(it -> slotsOf(List.of(it), minutes).isEmpty());
  }

  @AssertTrue(message = "면접 시간은 200개까지 열 수 있어요. 날이나 시간을 줄여 주세요.")
  public boolean isFewEnough() {
    return !isFilled() || slotsOf(windows, minutes).size() <= MAX_SLOTS;
  }

  @AssertTrue(message = "답을 받는 마감은 첫 면접보다 먼저여야 해요.")
  public boolean isAnsweredBeforeInterview() {
    return !isFilled() || answerUntil == null || slotsOf(windows, minutes).stream().allMatch(answerUntil::isBefore);
  }

  // 빈 값은 다른 확인이 알려 준다
  private boolean isFilled() {
    return windows != null && minutes != null && minutes > 0
        && windows.stream().allMatch(it -> it != null && it.day() != null && it.startsTime() != null && it.endsTime() != null);
  }
}
