package com.twinfang.sejongcampus.club.application.dto.response;

import java.util.List;

/** 부원으로 넣은 학번, 이미 부원인 학번, 가입하지 않은 학번 */
public record ClubMemberAddedResponse(List<String> added, List<String> already, List<String> unknown) {
}
