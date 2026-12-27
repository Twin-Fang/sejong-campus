package com.twinfang.sejongcampus.emoticon.application.dto.response;

import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** applicant는 신청한 학생이고, 관리자가 만들었거나 탈퇴했으면 null이다. 학생이 직접 내렸으면 handledBy가 null이다 */
public record AdminEmoticonPackResponse(UUID id, String name, String summary, String maker, EmoticonPackStatus status, String rejectReason,
    boolean defaultPack, int receivedCount, long version, Instant createdAt, Instant publishedAt, Instant handledAt, String handledBy,
    Applicant applicant, List<EmoticonResponse> emoticons) {

  public record Applicant(UUID memberId, String studentId, String name) {
  }

  public static AdminEmoticonPackResponse of(EmoticonPack pack, int receivedCount, Applicant applicant, List<EmoticonResponse> emoticons) {
    return new AdminEmoticonPackResponse(pack.getId(), pack.getName(), pack.getSummary(), pack.getMaker(), pack.getStatus(),
        pack.getRejectReason(), pack.isDefaultPack(), receivedCount, pack.getVersion(), pack.getCreatedAt(), pack.getPublishedAt(),
        pack.getHandledAt(), pack.getHandledBy(), applicant, emoticons);
  }
}
