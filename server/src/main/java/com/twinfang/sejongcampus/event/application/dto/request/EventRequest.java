package com.twinfang.sejongcampus.event.application.dto.request;

import com.twinfang.sejongcampus.event.core.EventHostType;
import com.twinfang.sejongcampus.member.core.Departments;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 올리는 곳은 올릴 때만 쓰고 고칠 때는 버린다. lateMinutes가 null이면 늦어도 넘기지 않고, departments가 비어 있으면 모든 학과가 신청한다 */
public record EventRequest(
    @NotNull(message = "올리는 곳을 골라 주세요.") EventHostType hostType,
    @NotNull(message = "올리는 곳을 골라 주세요.") UUID hostId,
    @NotBlank(message = "행사 이름을 적어 주세요.") @Size(max = 60, message = "행사 이름은 60자까지 쓸 수 있어요.") String name,
    @Size(max = 1000, message = "안내는 1,000자까지 쓸 수 있어요.") String description,
    @NotBlank(message = "받는 곳을 적어 주세요.") @Size(max = 100, message = "받는 곳은 100자까지 쓸 수 있어요.") String place,
    @NotNull(message = "받기 시작하는 시간을 골라 주세요.") Instant receiveStartsAt,
    @NotNull(message = "받는 시간이 끝나는 때를 골라 주세요.") Instant receiveEndsAt,
    @NotNull(message = "몇 명에게 줄지 적어 주세요.") @Min(value = 1, message = "1명부터 정할 수 있어요.")
    @Max(value = 10000, message = "10,000명까지 정할 수 있어요.") Integer capacity,
    @NotBlank(message = "어떻게 정할지 골라 주세요.") String method,
    @NotNull(message = "신청을 여는 시간을 골라 주세요.") Instant opensAt,
    @NotNull(message = "신청을 마감하는 시간을 골라 주세요.") Instant closesAt,
    @Min(value = 1, message = "1분부터 정할 수 있어요.") @Max(value = 1440, message = "24시간까지 정할 수 있어요.") Integer lateMinutes,
    @NotNull(message = "휴학생도 신청할 수 있는지 골라 주세요.") Boolean leaveAllowed,
    @Size(max = 100, message = "학과를 다시 골라 주세요.") List<String> departments) {

  public EventRequest {
    description = description == null || description.isBlank() ? null : description.strip();
    departments = departments == null ? List.of() : departments.stream().distinct().sorted().toList();
  }

  @AssertTrue(message = "받는 시간이 끝나는 때를 시작하는 때보다 늦게 골라 주세요.")
  public boolean isReceiveOrdered() {
    return receiveStartsAt == null || receiveEndsAt == null || receiveEndsAt.isAfter(receiveStartsAt);
  }

  @AssertTrue(message = "신청을 마감하는 때를 여는 때보다 늦게 골라 주세요.")
  public boolean isApplyOrdered() {
    return opensAt == null || closesAt == null || closesAt.isAfter(opensAt);
  }

  @AssertTrue(message = "신청은 받는 시간이 끝나기 전에 마감해 주세요.")
  public boolean isClosedBeforeEnd() {
    return closesAt == null || receiveEndsAt == null || !closesAt.isAfter(receiveEndsAt);
  }

  @AssertTrue(message = "학과를 다시 골라 주세요.")
  public boolean isDepartmentsKnown() {
    return departments.stream().allMatch(Departments::contains);
  }
}
