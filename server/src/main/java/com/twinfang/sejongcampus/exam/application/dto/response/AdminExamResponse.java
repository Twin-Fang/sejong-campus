package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

// 판매자가 탈퇴했으면 seller가 null이다
public record AdminExamResponse(ExamSummaryResponse exam, String description, UUID sellerId, String seller, Instant removedAt,
    String handledBy, List<Takedown> takedowns, List<String> reports, List<FileResponse> files) {

  public record Takedown(String name, String email, String reason, Instant createdAt) {
  }
}
