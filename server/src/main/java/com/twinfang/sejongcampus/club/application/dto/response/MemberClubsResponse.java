package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.JoinedClub;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.ManagedClub;
import java.util.List;

/** 한 학생이 부원인 동아리와 운영진인 동아리 */
public record MemberClubsResponse(List<JoinedClub> joined, List<ManagedClub> managed) {
}
