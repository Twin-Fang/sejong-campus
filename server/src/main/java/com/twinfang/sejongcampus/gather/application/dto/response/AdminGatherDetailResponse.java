package com.twinfang.sejongcampus.gather.application.dto.response;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomResponse;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketDetailResponse.Report;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** actions는 이 글을 숨기고, 되돌리고, 끝내고, 신고를 처리한 기록이다 */
public record AdminGatherDetailResponse(AdminGatherItemResponse post, String content, List<Participant> participants, List<Report> reports,
    List<AdminChatRoomResponse> rooms, List<Action> actions) {

  /** selected가 거짓이면 지원하고 기다리는 학생이다 */
  public record Participant(UUID memberId, String studentId, String name, String major, String role, String message, boolean selected,
      Instant joinedAt) {
  }

  public record Action(String type, String adminName, Instant createdAt) {
  }
}
