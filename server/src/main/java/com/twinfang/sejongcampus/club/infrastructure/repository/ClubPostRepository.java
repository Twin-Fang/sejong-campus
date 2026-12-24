package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ClubPostRepository extends JpaRepository<ClubPost, UUID> {

  List<ClubPost> findByTypeAndHiddenAtIsNull(ClubPostType type);

  List<ClubPost> findByClubIdOrderByCreatedAtDescId(UUID clubId);

  Optional<ClubPost> findByIdAndClubId(UUID id, UUID clubId);
}
