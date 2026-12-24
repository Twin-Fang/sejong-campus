package com.twinfang.sejongcampus.space.application.dto.request;

import com.twinfang.sejongcampus.space.core.Companion;
import com.twinfang.sejongcampus.space.core.SpaceKind;
import com.twinfang.sejongcampus.space.core.SpaceSlot;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

public record SpaceReservationRequest(
    @NotNull(message = "공간을 골라 주세요.") SpaceKind kind,
    @NotBlank(message = "방을 골라 주세요.") String roomId,
    @NotNull(message = "날짜를 골라 주세요.") LocalDate date,
    @NotNull(message = "시작 시간을 골라 주세요.") LocalTime start,
    @Min(value = 1, message = "1시간이나 2시간을 골라 주세요.") @Max(value = 2, message = "1시간이나 2시간을 골라 주세요.") int hours,
    @NotNull(message = "함께 쓸 사람을 넣어 주세요.") @Size(max = 11, message = "정원보다 많이 넣었어요. 인원을 줄여 주세요.")
    List<@NotNull(message = "함께 쓸 사람을 다시 확인해 주세요.") @Valid Companion> companions) {

  public SpaceSlot toSlot() {
    return new SpaceSlot(kind, roomId, date, start, hours);
  }

  // 로그에 다른 학생의 정보가 찍히지 않게 한다
  @Override
  public String toString() {
    return "SpaceReservationRequest[]";
  }
}
