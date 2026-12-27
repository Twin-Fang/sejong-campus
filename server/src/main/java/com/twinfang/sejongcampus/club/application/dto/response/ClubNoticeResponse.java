package com.twinfang.sejongcampus.club.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 부원에게만 보이는 공지. content는 하나를 열 때만 있고 목록에서는 null이다. author는 탈퇴했거나 관리자가 쓰면 null이다.
 * readCount, total, remindedOn은 운영진에게만, unread(안 읽은 사람)는 운영진이 하나를 열 때만 준다
 */
public record ClubNoticeResponse(UUID id, String title, String content, String author, Instant createdAt, Instant updatedAt, boolean read,
    Integer readCount, Integer total, LocalDate remindedOn, List<ClubPersonResponse> unread) {
}
