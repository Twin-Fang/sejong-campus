package com.twinfang.sejongcampus.market.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.util.List;

public record MarketItemResponse(MarketItemSummaryResponse item, String content, boolean mine, List<FileResponse> images) {
}
