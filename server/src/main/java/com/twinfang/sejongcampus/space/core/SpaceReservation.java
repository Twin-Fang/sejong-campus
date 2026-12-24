package com.twinfang.sejongcampus.space.core;

import com.fasterxml.jackson.annotation.JsonFormat;
import java.time.LocalDate;
import java.time.LocalTime;

// 본인의 예약 하나. id는 취소할 때 쓰는 학교의 예약번호이고, 학교 화면에서 읽지 못했거나 취소할 수 없으면 null이다
public record SpaceReservation(
    String id, SpaceKind kind, String room, LocalDate date,
    @JsonFormat(pattern = "HH:mm") LocalTime start, @JsonFormat(pattern = "HH:mm") LocalTime end, Status status, boolean cancelable) {

  public enum Status { RESERVED, USED, CANCELED, NO_SHOW }
}
