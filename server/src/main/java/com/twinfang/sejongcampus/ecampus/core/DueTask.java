package com.twinfang.sejongcampus.ecampus.core;

import java.time.Instant;
import java.util.UUID;

/** 한 회원이 아직 내지 않은 과제나 다 보지 않은 영상 하나 */
public record DueTask(UUID memberId, UUID id, long courseId, String courseName, TaskKind kind, String title, Instant endsAt) {
}
