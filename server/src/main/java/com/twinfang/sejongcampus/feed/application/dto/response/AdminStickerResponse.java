package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.feed.core.StickerType;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 신고된 스토리에서 관리자가 보는 스티커. answers는 질문의 답이고, 숨기거나 지운 것도 준다 */
public record AdminStickerResponse(UUID id, StickerType type, String text, String url, String emoji, List<String> options, Student mention, List<Answer> answers) {

  public record Student(UUID memberId, String studentId, String name) {
  }

  public record Answer(UUID id, Student member, String content, boolean hidden, Instant deletedAt, Instant createdAt) {
  }

  public AdminStickerResponse withAnswers(List<Answer> answers) {
    return new AdminStickerResponse(id, type, text, url, emoji, options, mention, answers);
  }
}
