package com.twinfang.sejongcampus.classroom.core;

// autoConfirmed면 신청하자마자 확정된다. remark는 학교가 적어 둔 대여 대상 같은 안내이고 없으면 null이다
public record Classroom(String id, String building, String room, int capacity, boolean autoConfirmed, String remark) {
}
