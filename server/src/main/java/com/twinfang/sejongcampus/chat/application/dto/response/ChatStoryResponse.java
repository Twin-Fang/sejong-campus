package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.UUID;

/** 답장한 스토리. memberId는 올린 회원이다. 사라졌거나 지금 볼 수 없으면 모든 값이 null이다 */
public record ChatStoryResponse(UUID id, UUID memberId, String photoPath) {

  public static final ChatStoryResponse UNAVAILABLE = ofId(null);

  /** 볼 수 있는지 확인하기 전의 값 */
  public static ChatStoryResponse ofId(UUID id) {
    return new ChatStoryResponse(id, null, null);
  }
}
