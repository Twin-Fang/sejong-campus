package com.twinfang.sejongcampus.meet.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.meet.core.MeetTime;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;
import java.util.UUID;

/**
 * 방 하나. 칸은 30분이고 시작 시각으로 가리킨다. busySlots는 내 수업과 겹치는 칸이고 나에게만 준다.
 * creator는 내가 만든 방인지, invitePath는 앞에 웹 주소를 붙여 쓰는 초대 링크다. confirmed는 정하기 전이면 null이다
 */
public record MeetResponse(UUID id, String name, boolean creator, List<LocalDate> dates, String startTime, String endTime,
    String invitePath, MeetTime confirmed, List<ParticipantResponse> participants, List<LocalDateTime> busySlots,
    List<RecommendationResponse> recommendations) {

  /** responded가 거짓이면 아직 고르지 않았고, 참인데 slots가 비어 있으면 되는 시간이 없다. 만든 사람이 맨 앞이다 */
  public record ParticipantResponse(UUID memberId, String name, Avatar avatar, String photoUrl, boolean me, boolean responded, List<LocalDateTime> slots) {
  }

  public record RecommendationResponse(LocalDate date, String startTime, String endTime, Set<UUID> memberIds) {
  }
}
