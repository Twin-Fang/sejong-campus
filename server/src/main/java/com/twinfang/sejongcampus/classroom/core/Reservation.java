package com.twinfang.sejongcampus.classroom.core;

import java.time.LocalDate;
import java.time.LocalTime;

// 본인의 강의실 예약. 사용허가서에 옮겨 적을 값을 모두 담는다. confirmed가 거짓이면 학교가 아직 확인하고 있다
public record Reservation(
    String number, boolean confirmed, String building, String room, LocalDate date, LocalTime start, LocalTime end, int people,
    String purpose, String organization, String professor, String phone, String studentId, String name, String department) {
}
