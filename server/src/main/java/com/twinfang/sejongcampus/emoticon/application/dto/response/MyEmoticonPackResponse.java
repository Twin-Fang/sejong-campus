package com.twinfang.sejongcampus.emoticon.application.dto.response;

import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 내가 만들어 신청한 묶음 */
public record MyEmoticonPackResponse(UUID id, String name, String summary, String maker, EmoticonPackStatus status, String rejectReason,
    int receivedCount, Instant createdAt, List<EmoticonResponse> emoticons) {

  public static MyEmoticonPackResponse of(EmoticonPack pack, int receivedCount, List<EmoticonResponse> emoticons) {
    return new MyEmoticonPackResponse(pack.getId(), pack.getName(), pack.getSummary(), pack.getMaker(), pack.getStatus(),
        pack.getRejectReason(), receivedCount, pack.getCreatedAt(), emoticons);
  }
}
