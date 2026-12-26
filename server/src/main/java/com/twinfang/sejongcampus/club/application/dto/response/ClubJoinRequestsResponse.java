package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository.RequestRow;
import java.util.List;

/** 승인을 기다리는 신청. accepting은 초대 링크가 있고 새 신청을 받는지, rejectReason은 거절할 때 미리 채울 글이다 */
public record ClubJoinRequestsResponse(boolean accepting, String rejectReason, List<RequestRow> requests) {
}
