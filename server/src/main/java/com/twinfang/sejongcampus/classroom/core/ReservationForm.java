package com.twinfang.sejongcampus.classroom.core;

// 신청할 때 학생이 적는 내용
public record ReservationForm(String purpose, String organization, String professor, String phone) {
}
