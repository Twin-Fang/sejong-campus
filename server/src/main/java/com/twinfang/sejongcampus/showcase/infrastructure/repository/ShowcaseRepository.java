package com.twinfang.sejongcampus.showcase.infrastructure.repository;

import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;

public interface ShowcaseRepository extends JpaRepository<Showcase, UUID> {

  List<Showcase> findByStatusOrderByCreatedAtDescId(ShowcaseStatus status);

  Page<Showcase> findByStatusOrderByCreatedAtDescId(ShowcaseStatus status, Pageable pageable);

  Optional<Showcase> findByIdAndStatus(UUID id, ShowcaseStatus status);

  List<Showcase> findByMemberIdOrderByCreatedAtDescId(UUID memberId);

  // 이미지만 바꿔도 버전이 올라가야 관리자가 보지 못한 이미지가 승인되지 않는다
  @Lock(LockModeType.OPTIMISTIC_FORCE_INCREMENT)
  Optional<Showcase> findForUpdateByIdAndMemberId(UUID id, UUID memberId);

  Optional<Showcase> findByIdAndMemberId(UUID id, UUID memberId);

  int countByMemberId(UUID memberId);
}
