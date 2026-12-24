package com.twinfang.sejongcampus.space.core;

import java.util.List;

// 열람실의 좌석 배치도. 좌석은 가로 35, 세로 36이고 x와 y는 왼쪽 위 모서리다
public record ReadingRoomMap(int id, String name, int width, int height, List<Seat> seats) {

  public record Seat(int number, int x, int y, boolean free) {
  }
}
