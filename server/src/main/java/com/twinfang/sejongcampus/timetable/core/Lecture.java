package com.twinfang.sejongcampus.timetable.core;

import java.math.BigDecimal;
import java.util.List;
import java.util.Objects;

// 개설 강의 하나. 학과가 다르면 학수번호와 분반이 같아도 시간과 교수가 다른 강의라 key에 학과까지 넣는다
// area는 균형교양의 영역, remark는 수강대상과 유의사항, onlineType과 teachingType은 학교가 적은 글 그대로다
// 정해지지 않은 교수와 강의실은 빈 글자이고, 시간이 정해지지 않았으면 slots가 비어 있다
public record Lecture(String key, String courseNumber, String section, String name, String category, BigDecimal credits,
    String department, String gradeLevel, String instructor, String room, List<Slot> slots,
    String area, String remark, String onlineType, String teachingType) {

  // 이 값들을 더하기 전에 저장한 강의에는 값이 없다
  public Lecture {
    area = Objects.requireNonNullElse(area, "");
    remark = Objects.requireNonNullElse(remark, "");
    onlineType = Objects.requireNonNullElse(onlineType, "");
    teachingType = Objects.requireNonNullElse(teachingType, "");
  }

  // start와 end는 09:00 형식이라 글자 순서가 시간 순서와 같다
  public record Slot(String day, String start, String end) {

    private boolean overlaps(Slot other) {
      return day.equals(other.day) && start.compareTo(other.end) < 0 && other.start.compareTo(end) < 0;
    }
  }

  // 같은 과목이거나 시간이 겹치면 함께 들을 수 없다
  public boolean conflictsWith(Lecture other) {
    return courseNumber.equals(other.courseNumber)
        || slots.stream().anyMatch(slot -> other.slots.stream().anyMatch(slot::overlaps));
  }
}
