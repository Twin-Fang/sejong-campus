package com.twinfang.sejongcampus.game.core;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;

/** 방장이 고른 것. 게임을 바꿔도 다른 게임에서 고른 것이 남게 셋을 함께 담는다 */
public record GameSetup(@NotNull @Valid Lunch lunch, @NotNull @Valid Ladder ladder, @NotNull @Valid Wheel wheel) {

  /** cafeteria면 오늘의 교내 식당에서, 아니면 음식 종류에서 고른다. excludedNames는 하나씩 뺀 음식의 이름이다 */
  public record Lunch(boolean cafeteria, @NotNull @Size(max = 100) List<@NotNull UUID> excludedCategoryIds,
      @NotNull @Size(max = 500) List<@NotBlank @Size(max = 100) String> excludedNames) {
  }

  /** 사람은 방에 있는 학생이다. 결과가 사람보다 적으면 나머지는 "통과"다 */
  public record Ladder(@NotNull @Size(max = 8, message = "결과는 8개까지 적을 수 있어요.")
      List<@NotBlank(message = "빈 결과를 채워 주세요.") @Size(max = 10, message = "결과는 10자까지 적을 수 있어요.") String> outcomes) {
  }

  /** people이면 방에 있는 사람으로, 아니면 items로 돌린다 */
  public record Wheel(boolean people, @NotNull @Size(max = 12, message = "항목은 12개까지 적을 수 있어요.") List<@NotNull @Valid WheelItem> items) {

    @JsonIgnore
    @AssertTrue(message = "항목을 두 개 이상 적어 주세요.")
    public boolean isPlayable() {
      return people || items == null || items.size() > 1;
    }
  }

  public record WheelItem(@NotBlank(message = "빈 항목을 채워 주세요.") @Size(max = 12, message = "항목은 12자까지 적을 수 있어요.") String name,
      @Min(1) @Max(9) int weight) {
  }

  /** 학생이 직접 적은 글 */
  public Stream<String> texts() {
    return Stream.concat(ladder.outcomes().stream(), wheel.items().stream().map(WheelItem::name));
  }
}
