package com.twinfang.sejongcampus.emoticon.application.dto.response;

import java.util.UUID;

/** 메시지에 있는 이모티콘. 막은 묶음이면 id 말고는 모두 null이다 */
public record SentEmoticonResponse(UUID id, UUID packId, String name, String url) {

  /** 그림을 채우기 전의 값이자, 볼 수 없는 이모티콘 */
  public static SentEmoticonResponse ofId(UUID id) {
    return new SentEmoticonResponse(id, null, null, null);
  }
}
