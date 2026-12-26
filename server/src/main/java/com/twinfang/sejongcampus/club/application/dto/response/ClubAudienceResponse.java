package com.twinfang.sejongcampus.club.application.dto.response;

/** 받을 사람이 있는 동아리와 사람 수. emptyClubCount는 받을 사람이 없는 동아리 수다 */
public record ClubAudienceResponse(int clubCount, int emptyClubCount, int memberCount) {
}
