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
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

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

  // 엔티티의 조건이 지운 것을 빼므로 SQL로 찾는다
  @Query(value = "SELECT * FROM showcase WHERE deleted_at IS NOT NULL ORDER BY deleted_at DESC, id",
      countQuery = "SELECT count(*) FROM showcase WHERE deleted_at IS NOT NULL", nativeQuery = true)
  Page<Showcase> findDeleted(Pageable pageable);

  // 회원을 지운 뒤에 부른다. 지우지 않은 소개는 신청한 회원이 탈퇴해도 남긴다
  @Modifying
  @Query(value = "DELETE FROM showcase WHERE member_id IS NULL AND deleted_at IS NOT NULL", nativeQuery = true)
  void purgeWithdrawn();
}
