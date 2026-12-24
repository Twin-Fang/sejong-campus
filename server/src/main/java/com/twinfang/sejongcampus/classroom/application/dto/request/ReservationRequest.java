package com.twinfang.sejongcampus.classroom.application.dto.request;

import com.twinfang.sejongcampus.classroom.core.ClassroomSlot;
import com.twinfang.sejongcampus.classroom.core.ReservationForm;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.time.LocalTime;

public record ReservationRequest(
    @NotBlank(message = "강의실을 골라 주세요.") String classroomId,
    @NotNull(message = "날짜를 골라 주세요.") LocalDate date,
    @NotNull(message = "시작 시간을 골라 주세요.") LocalTime start,
    @NotNull(message = "끝 시간을 골라 주세요.") LocalTime end,
    @Min(value = 1, message = "인원을 적어 주세요.") int people,
    @NotBlank(message = "사용 목적을 적어 주세요.") @Size(max = 100, message = "사용 목적을 100자 이하로 적어 주세요.") String purpose,
    @NotBlank(message = "소속 단체를 적어 주세요.") @Size(max = 50, message = "소속 단체를 50자 이하로 적어 주세요.") String organization,
    @NotBlank(message = "지도교수를 적어 주세요.") @Size(max = 50, message = "지도교수를 50자 이하로 적어 주세요.") String professor,
    @NotNull(message = "전화번호를 적어 주세요.")
    @Pattern(regexp = "01\\d-\\d{3,4}-\\d{4}", message = "전화번호를 010-0000-0000처럼 적어 주세요.") String phone,
    @AssertTrue(message = "유의사항을 확인해 주세요.") boolean noticeRead) {

  public ClassroomSlot toSlot() {
    return new ClassroomSlot(date, start, end, people);
  }

  public ReservationForm toForm() {
    return new ReservationForm(purpose.strip(), organization.strip(), professor.strip(), phone);
  }
}
