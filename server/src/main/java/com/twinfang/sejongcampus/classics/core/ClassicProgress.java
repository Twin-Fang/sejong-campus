package com.twinfang.sejongcampus.classics.core;

import java.util.List;

// 영역마다 채워야 하는 권수와 인증한 권수. 인증한 권수는 학교가 채워야 하는 권수까지만 세어 준다
public record ClassicProgress(List<Area> areas, List<ClassicReservation> reservations) {

  public record Area(String name, int required, int certified) {
  }
}
