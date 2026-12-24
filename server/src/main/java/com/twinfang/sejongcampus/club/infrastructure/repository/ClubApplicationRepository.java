package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubApplication;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;

public interface ClubApplicationRepository extends JpaRepository<ClubApplication, UUID> {

  boolean existsByClubIdAndMemberIdAndStatus(UUID clubId, UUID memberId, ClubApplicationStatus status);

  List<ClubApplication> findByMemberIdOrderByCreatedAtDescId(UUID memberId);

  // 두 관리자가 동시에 처리하지 못하게 잠근다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  Optional<ClubApplication> findForUpdateById(UUID id);
}
