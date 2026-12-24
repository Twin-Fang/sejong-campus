package com.twinfang.sejongcampus.market.application.dto.response;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomResponse;
import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record AdminMarketDetailResponse(AdminMarketItemResponse post, String content, List<FileResponse> images,
    List<Participant> participants, List<Report> reports, List<AdminChatRoomResponse> rooms) {

  /** 참여하거나 지원한 학생. selected는 심부름을 맡은 학생이다 */
  public record Participant(UUID memberId, String studentId, String name, String major, boolean selected, Instant joinedAt) {
  }

  /** 처리하기 전이면 handledAt과 handledBy가 null이다 */
  public record Report(ReportReason reason, String detail, Instant createdAt, Instant handledAt, String handledBy, Reporter reporter) {
  }
}
