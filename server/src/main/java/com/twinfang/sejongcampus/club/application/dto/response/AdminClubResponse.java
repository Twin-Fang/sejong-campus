package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.Manager;
import java.util.List;

public record AdminClubResponse(ClubResponse club, List<Manager> managers) {
}
