package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubApplication;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository.WaitingClub;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.JoinedClub;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.ManagedClub;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** joined는 내가 부원인 동아리, waiting은 가입 승인을 기다리는 동아리다. transferCode는 다른 운영진이 나에게 동아리를 넘길 때 적는 코드다 */
public record MyClubsResponse(List<UUID> saved, List<JoinedClub> joined, List<WaitingClub> waiting, List<ManagedClub> managed,
    List<Application> applications, String transferCode) {

  public record Application(UUID id, UUID clubId, String role, ClubApplicationStatus status, String rejectReason, Instant createdAt) {

    public static Application from(ClubApplication application) {
      return new Application(application.getId(), application.getClubId(), application.getRole(), application.getStatus(),
          application.getRejectReason(), application.getCreatedAt());
    }
  }
}
