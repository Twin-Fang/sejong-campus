package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.core.ExamRefundStatus;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;

// 사기 전에는 files의 이름을 알 수 없게 비우고 개수만 준다
public record ExamDetailResponse(ExamSummaryResponse exam, String description, boolean mine, boolean owned, boolean liked,
    boolean disliked, boolean hasPreview, int price, int fileCount, List<FileResponse> files, int refundRequestDays, Refund refund) {

  // 가장 최근 구매의 환불. until은 지금 요청할 수 있을 때만, status는 요청했을 때만 있다
  public record Refund(Instant until, ExamRefundStatus status) {
  }
}
