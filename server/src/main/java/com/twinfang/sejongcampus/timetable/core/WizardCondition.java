package com.twinfang.sejongcampus.timetable.core;

import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.ArrayList;
import java.util.List;

// 시간표에 바라는 것. avoidBackToBack만 되도록 지키고 나머지는 꼭 지킨다. 정하지 않은 시각은 null이다
public record WizardCondition(
    @NotNull @Size(max = 6) List<@Pattern(regexp = DAY) String> freeDays,
    @Pattern(regexp = TIME) String startAfter, @Pattern(regexp = TIME) String endBefore,
    @NotNull @Size(max = 10) List<@NotNull @Valid Block> blocks,
    @Min(1) @Max(24) int minCredits, @Min(1) @Max(24) int maxCredits,
    boolean excludeOnline, boolean avoidBackToBack, @NotNull @Size(max = 10) List<@NotNull String> excludeInstructors) {

  private static final String DAY = "[월화수목금토일]";
  private static final String TIME = "([01]\\d|2[0-4]):[0-5]\\d";

  // 수업을 넣지 않을 시간. day가 비어 있으면 모든 요일이다
  public record Block(@Pattern(regexp = DAY) String day, @NotNull @Pattern(regexp = TIME) String start,
      @NotNull @Pattern(regexp = TIME) String end) {

    private boolean overlaps(Slot slot) {
      return (day == null || day.equals(slot.day())) && slot.start().compareTo(end) < 0 && start.compareTo(slot.end()) < 0;
    }

    private String label() {
      return "%s %s~%s".formatted(day == null ? "매일" : day + "요일", start, end);
    }
  }

  // 조건 하나씩의 이름과, 그 조건만 뺀 나머지
  public record Relaxed(String label, WizardCondition condition) {
  }

  public boolean allows(Lecture lecture) {
    return lecture.slots().stream().noneMatch(slot -> freeDays.contains(slot.day())
        || startAfter != null && slot.start().compareTo(startAfter) < 0
        || endBefore != null && slot.end().compareTo(endBefore) > 0
        || blocks.stream().anyMatch(block -> block.overlaps(slot)))
        && !(excludeOnline && !lecture.onlineType().isEmpty())
        && (lecture.instructor().isEmpty() || !excludeInstructors.contains(lecture.instructor()));
  }

  public List<Relaxed> relaxEach() {
    List<Relaxed> relaxed = new ArrayList<>();
    freeDays.forEach(day -> relaxed.add(new Relaxed(day + "요일 비우기", with(without(freeDays, day), startAfter, endBefore, blocks, excludeOnline, excludeInstructors))));
    if (startAfter != null) {
      relaxed.add(new Relaxed(startAfter + " 이후 시작", with(freeDays, null, endBefore, blocks, excludeOnline, excludeInstructors)));
    }
    if (endBefore != null) {
      relaxed.add(new Relaxed(endBefore + " 전에 끝", with(freeDays, startAfter, null, blocks, excludeOnline, excludeInstructors)));
    }
    blocks.forEach(block -> relaxed.add(new Relaxed(block.label() + " 비우기", with(freeDays, startAfter, endBefore, without(blocks, block), excludeOnline, excludeInstructors))));
    if (excludeOnline) {
      relaxed.add(new Relaxed("온라인 강의 빼기", with(freeDays, startAfter, endBefore, blocks, false, excludeInstructors)));
    }
    excludeInstructors.forEach(name -> relaxed.add(new Relaxed(name + " 교수님 빼기", with(freeDays, startAfter, endBefore, blocks, excludeOnline, without(excludeInstructors, name)))));
    return relaxed;
  }

  private WizardCondition with(List<String> freeDays, String startAfter, String endBefore, List<Block> blocks, boolean excludeOnline,
      List<String> excludeInstructors) {
    return new WizardCondition(freeDays, startAfter, endBefore, blocks, minCredits, maxCredits, excludeOnline, avoidBackToBack, excludeInstructors);
  }

  private static <T> List<T> without(List<T> values, T value) {
    return values.stream().filter(it -> !it.equals(value)).toList();
  }
}
