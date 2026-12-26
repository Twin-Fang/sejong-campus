package com.twinfang.sejongcampus.club.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 관리자가 보는 안내. clubs가 null이면 모든 동아리다. total은 지금의 회장단이라 보낼 때와 다를 수 있다.
 * unread(안 읽은 사람)는 하나를 열 때만 있고 목록에서는 null이다
 */
public record AdminClubGuideResponse(UUID id, String title, String content, boolean presidentOnly, List<String> clubs, String sentBy, Instant createdAt,
    int readCount, int total, LocalDate remindedOn, List<Leader> unread) {

  public AdminClubGuideResponse withUnread(List<Leader> unread) {
    return new AdminClubGuideResponse(id, title, content, presidentOnly, clubs, sentBy, createdAt, readCount, total, remindedOn, unread);
  }

  /** clubs는 맡은 동아리와 권한이다. 예: 별빛천문회 회장 */
  public record Leader(String name, String clubs) {
  }
}
