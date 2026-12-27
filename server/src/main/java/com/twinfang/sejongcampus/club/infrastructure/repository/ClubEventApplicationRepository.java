package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventApplication;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ClubEventApplicationRepository extends JpaRepository<ClubEventApplication, UUID> {

  Optional<ClubEventApplication> findByEventIdAndMemberId(UUID eventId, UUID memberId);

  List<ClubEventApplication> findByEventIdInAndMemberId(Collection<UUID> eventIds, UUID memberId);

  List<ClubEventApplication> findByEventIdOrderBySubmittedAtDescId(UUID eventId);

  long countByEventId(UUID eventId);

  boolean existsByEventId(UUID eventId);
}
