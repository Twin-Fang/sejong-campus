package com.twinfang.sejongcampus.space.core;

import java.util.List;

// incomplete면 학교 내역에 읽지 못한 예약이 있다. 학교 홈페이지에서 확인하도록 안내한다
public record MySpaces(List<SpaceReservation> reservations, boolean incomplete) {
}
