package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.mission.core.EventMethod;
import com.twinfang.sejongcampus.mission.core.MissionState;

/** 크레딧 이벤트에만 있는 값. 참여와 받기는 /api/me/missions의 주소를 그대로 쓴다 */
public record CreditEventResponse(int amount, int claimLimit, EventMethod method, String url, MissionState state) {
}
