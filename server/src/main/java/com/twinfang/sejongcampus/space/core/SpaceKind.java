package com.twinfang.sejongcampus.space.core;

import java.util.List;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

// 학교 예약 화면은 방을 최대 3개씩 묶어 보여 준다. 묶음의 순서와 방은 이슈 #583에서 확인했다
@Getter
@RequiredArgsConstructor
public enum SpaceKind {
  STUDY("S1", "sroomMap.php", "/relation/studyroom", List.of(
      new Group(12, 0, 6, List.of("01")),
      new Group(6, 0, 3, List.of("02", "03", "04")),
      new Group(6, 1, 3, List.of("05", "06", "07")),
      new Group(6, 2, 3, List.of("08", "09", "10")),
      new Group(6, 3, 3, List.of("11", "12", "13")))),
  LOUNGE("S3", "loungeMap.php", "/relation/sloungeroom", List.of(
      new Group(6, 0, 3, List.of("SL1", "SL2", "SL8")),
      new Group(6, 1, 3, List.of("SL9", "SL10", "SL11")),
      new Group(6, 2, 3, List.of("SL12", "SL13", "SL14")),
      new Group(4, 0, 2, List.of("SL3", "SL4", "SL5")),
      new Group(4, 1, 2, List.of("SL6", "SL15", "SL16")),
      new Group(4, 2, 2, List.of("SL17", "SL18", "SL19"))));

  // capacity와 seq는 학교 주소의 seatCnt와 seq다
  public record Group(int capacity, int seq, int minPeople, List<String> rooms) {
  }

  private final String code;
  private final String mapPage;
  private final String entryPath;
  private final List<Group> groups;

  public Group groupOf(String room) {
    return groups.stream().filter(group -> group.rooms().contains(room)).findFirst().orElse(null);
  }
}
