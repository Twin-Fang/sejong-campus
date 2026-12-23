package com.twinfang.sejongcampus.mission.application.dto;

// id가 없으면 받을 수 있는 것을 모두 받는다
public record MissionClaimRequest(String id) {
}
