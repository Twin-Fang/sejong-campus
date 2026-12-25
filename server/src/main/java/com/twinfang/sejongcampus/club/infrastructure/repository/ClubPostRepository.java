package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface ClubPostRepository extends JpaRepository<ClubPost, UUID> {

  List<ClubPost> findByTypeAndHiddenAtIsNull(ClubPostType type);

  List<ClubPost> findByClubIdOrderByCreatedAtDescId(UUID clubId);

  // 고치는 것과 지우는 것이 겹치면 뒤에 온 쪽은 지운 글을 찾지 못한다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  Optional<ClubPost> findByIdAndClubId(UUID id, UUID clubId);

  // 엔티티의 조건이 지운 글을 빼므로 SQL로 찾는다
  @Query(value = "SELECT * FROM club_post WHERE club_id = :clubId AND deleted_at IS NOT NULL ORDER BY deleted_at DESC, id", nativeQuery = true)
  List<ClubPost> findDeleted(UUID clubId);

  /** 지원자는 글을 숨기거나 지운 뒤에도 자기 지원서를 본다 */
  @Query(value = "SELECT * FROM club_post WHERE id = :id", nativeQuery = true)
  Optional<ClubPost> findWithDeleted(UUID id);

  // 회원을 지운 뒤에 부른다. 지우지 않은 글은 쓴 운영진이 탈퇴해도 남긴다
  @Modifying
  @Query(value = "DELETE FROM club_post WHERE member_id IS NULL AND deleted_at IS NOT NULL", nativeQuery = true)
  void purgeWithdrawn();
}
