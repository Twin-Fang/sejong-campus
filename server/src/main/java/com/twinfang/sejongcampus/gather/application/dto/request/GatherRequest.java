package com.twinfang.sejongcampus.gather.application.dto.request;

import com.twinfang.sejongcampus.gather.core.GatherType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;

/**
 * 올리기와 고치기. 종류에 없는 값은 보내도 버린다. capacity는 글쓴이도 세고, 역할이 있는 종류는 역할의 인원으로 정한다.
 * deadline은 만나는 시각이거나 모집을 마치는 때다. 택시는 제목 대신 departure와 destination을, 강의 팀플은 courseNumber와 section을 보낸다
 */
public record GatherRequest(
    @NotNull(message = "무엇을 같이 할지 골라 주세요.") GatherType type,
    @Size(max = 100, message = "제목은 100자까지 쓸 수 있어요.") String title,
    @Size(max = 2000, message = "소개는 2,000자까지 쓸 수 있어요.") String content,
    @Size(max = 50, message = "장소는 50자까지 쓸 수 있어요.") String place,
    Boolean approval,
    Integer capacity,
    @NotNull(message = "날짜와 시간을 골라 주세요.") Instant deadline,
    @Size(max = 10, message = "역할은 10개까지 정할 수 있어요.") List<@NotNull @Valid Role> roles,
    @Size(max = 30, message = "출발하는 곳은 30자까지 쓸 수 있어요.") String departure,
    @Size(max = 30, message = "도착하는 곳은 30자까지 쓸 수 있어요.") String destination,
    @Min(value = 1, message = "예상 요금을 다시 확인해 주세요.") @Max(value = 1_000_000, message = "예상 요금은 100만 원까지 적을 수 있어요.") Integer fare,
    String courseNumber,
    String section,
    Boolean sectionOnly) {

  private static final int MAX_CAPACITY = 100;
  private static final int MAX_TAXI_CAPACITY = 4;

  public record Role(
      @NotBlank(message = "역할 이름을 적어 주세요.") @Size(max = 20, message = "역할 이름은 20자까지 쓸 수 있어요.") String name,
      @Min(value = 1, message = "역할마다 한 명 이상 정해 주세요.") @Max(value = 99, message = "인원은 모두 100명까지 정할 수 있어요.") int capacity) {

    public Role {
      name = name == null ? null : name.strip();
    }
  }

  public GatherRequest {
    boolean taxi = type == GatherType.TAXI;
    departure = taxi ? strip(departure) : null;
    destination = taxi ? strip(destination) : null;
    title = taxi ? departure + " → " + destination : strip(title);
    content = strip(content);
    place = strip(place);
    approval = !taxi && Boolean.TRUE.equals(approval);
    roles = type != null && type.hasRoles() && roles != null ? roles : List.of();
    if (type != null && type.hasRoles()) {
      capacity = 1 + roles.stream().mapToInt(role -> role == null ? 0 : role.capacity()).sum();
    }
    fare = taxi ? fare : null;
    boolean course = type == GatherType.COURSE;
    courseNumber = course ? courseNumber : null;
    section = course ? section : null;
    sectionOnly = course && Boolean.TRUE.equals(sectionOnly);
  }

  @AssertTrue(message = "제목을 적어 주세요.")
  public boolean isTitleWritten() {
    return type == GatherType.TAXI || !title.isEmpty();
  }

  @AssertTrue(message = "소개를 적어 주세요.")
  public boolean isContentWritten() {
    return type == GatherType.TAXI || !content.isEmpty();
  }

  @AssertTrue(message = "만날 곳을 적어 주세요.")
  public boolean isPlaceWritten() {
    return type == null || !type.isMeeting() || !place.isEmpty();
  }

  @AssertTrue(message = "찾는 역할을 하나 이상 정해 주세요.")
  public boolean isRoleChosen() {
    return type == null || !type.hasRoles() || !roles.isEmpty();
  }

  @AssertTrue(message = "같은 이름의 역할이 있어요.")
  public boolean isRoleUnique() {
    return roles.stream().map(role -> role == null ? null : role.name()).distinct().count() == roles.size();
  }

  @AssertTrue(message = "인원은 나를 포함해 2명부터 100명까지, 택시는 4명까지 정할 수 있어요.")
  public boolean isCapacityChosen() {
    return !isRoleChosen() || capacity != null && capacity >= 2 && capacity <= (type == GatherType.TAXI ? MAX_TAXI_CAPACITY : MAX_CAPACITY);
  }

  @AssertTrue(message = "출발하는 곳과 도착하는 곳을 서로 다르게 골라 주세요.")
  public boolean isRouteChosen() {
    return type != GatherType.TAXI || !departure.isEmpty() && !destination.isEmpty() && !departure.equals(destination);
  }

  private static String strip(String text) {
    return text == null ? "" : text.strip();
  }
}
