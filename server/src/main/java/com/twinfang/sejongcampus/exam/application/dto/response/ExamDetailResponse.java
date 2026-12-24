package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.util.List;

// 사기 전에는 files의 이름을 알 수 없게 비우고 개수만 준다
public record ExamDetailResponse(ExamSummaryResponse exam, String description, boolean mine, boolean owned, boolean liked,
    boolean disliked, boolean hasPreview, int price, int fileCount, List<FileResponse> files) {
}
