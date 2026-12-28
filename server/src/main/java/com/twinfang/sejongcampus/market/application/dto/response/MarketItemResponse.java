package com.twinfang.sejongcampus.market.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.List;

// participants는 글쓴이에게만 보내고 다른 학생에게는 빈 목록이다.
public record MarketItemResponse(MarketItemSummaryResponse item, String content, boolean mine, List<FileResponse> images,
    List<MarketParticipantResponse> participants, Avatar authorAvatar, String authorPhotoUrl) {
}
