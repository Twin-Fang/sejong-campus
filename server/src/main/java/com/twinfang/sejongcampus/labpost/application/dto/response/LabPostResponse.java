package com.twinfang.sejongcampus.labpost.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.util.List;

public record LabPostResponse(LabPostSummaryResponse post, String content, String applyMethod, boolean mine, boolean liked,
    int likeCount, List<FileResponse> files) {
}
