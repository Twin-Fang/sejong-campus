package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** 피드와 스토리에 보이는 학생. 전체 학번은 넣지 않는다 */
public record FeedMemberResponse(UUID memberId, String name, String admissionYear, String major, Avatar avatar) {
}
