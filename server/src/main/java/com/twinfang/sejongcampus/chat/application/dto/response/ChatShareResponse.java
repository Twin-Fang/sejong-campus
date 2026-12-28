package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/**
 * 채팅으로 보낸 피드의 글이나 스토리. memberId, name, avatar는 올린 학생의 것이고, official이면 단체의 것이다. logoUrl은 단체에만 있을 수 있다.
 * photoPath는 첫 사진이고 content는 본문의 앞 100자다. 사라졌거나 보는 사람이 지금 볼 수 없으면 type 말고는 모두 비어 있다
 */
public record ChatShareResponse(ChatShareType type, UUID id, UUID memberId, String name, Avatar avatar, String photoUrl, boolean official, String logoUrl,
    String photoPath, String content) {

  /** 볼 수 있는지 확인하기 전의 값. id가 null이면 볼 수 없는 것이다 */
  public static ChatShareResponse ofId(ChatShareType type, UUID id) {
    return new ChatShareResponse(type, id, null, null, null, null, false, null, null, null);
  }
}
