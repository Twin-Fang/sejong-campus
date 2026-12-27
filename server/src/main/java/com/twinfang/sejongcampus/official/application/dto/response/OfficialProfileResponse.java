package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.event.core.EventHostType;
import java.util.UUID;

/**
 * 단체의 프로필. role은 내가 맡은 역할의 이름이고 맡지 않았으면 null이다. leader면 운영자를 바꿀 수 있다.
 * open이 false면 맡은 학생에게만 나가고, 멈춘 까닭이 stopReason에 있다. deleted면 멈춘 것이 아니라 지운 계정이다. hasStory는 지금 볼 수 있는 스토리가 있는지다
 */
public record OfficialProfileResponse(UUID id, EventHostType type, String kind, String name, String introduction, String logoUrl, long followerCount,
    int postCount, boolean following, boolean notified, String role, boolean leader, boolean open, boolean deleted, String stopReason,
    boolean hasStory, boolean storySeen) {
}
