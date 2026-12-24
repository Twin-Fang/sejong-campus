package com.twinfang.sejongcampus.space.core;

import java.util.List;

// 예약하는 방 하나. free는 신청할 수 있는 한 시간짜리 칸의 시작 시간(10:00)이다
// unread면 학교가 이 방의 화면을 주지 않아 비었는지 모른다
public record SpaceRoom(String id, String name, int minPeople, int maxPeople, List<String> free, boolean unread) {
}
