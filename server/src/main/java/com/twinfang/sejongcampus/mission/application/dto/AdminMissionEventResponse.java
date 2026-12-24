package com.twinfang.sejongcampus.mission.application.dto;

import com.twinfang.sejongcampus.mission.core.MissionEvent;

public record AdminMissionEventResponse(MissionEvent event, int participants, long paid) {
}
