package com.twinfang.sejongcampus.mission.application.dto;

import com.twinfang.sejongcampus.mission.core.EventMethod;
import com.twinfang.sejongcampus.mission.core.MissionState;
import java.time.Instant;

// id는 받기 요청에 그대로 쓴다. method, url, endsAt은 이벤트에만 있다
public record MissionResponse(String id, String title, String description, int amount, MissionState state,
    EventMethod method, String url, Instant endsAt) {
}
