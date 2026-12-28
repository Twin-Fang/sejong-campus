package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;

/** 운영자로 넣기 전에 학번으로 찾은 학생 */
public record OfficialCandidateResponse(String name, String major, Avatar avatar, String photoUrl) {
}
