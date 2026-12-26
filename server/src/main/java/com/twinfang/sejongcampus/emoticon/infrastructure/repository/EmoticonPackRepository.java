package com.twinfang.sejongcampus.emoticon.infrastructure.repository;

import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface EmoticonPackRepository extends JpaRepository<EmoticonPack, UUID> {

  Page<EmoticonPack> findByStatusInOrderByPublishedAtDescId(Collection<EmoticonPackStatus> statuses, Pageable pageable);

  @Query(value = """
      SELECT p.* FROM emoticon_pack p
      LEFT JOIN (SELECT pack_id, count(*) AS received FROM member_emoticon_pack GROUP BY pack_id) r ON r.pack_id = p.id
      WHERE p.status IN (:statuses) ORDER BY coalesce(r.received, 0) DESC, p.published_at DESC, p.id""",
      countQuery = "SELECT count(*) FROM emoticon_pack WHERE status IN (:statuses)", nativeQuery = true)
  Page<EmoticonPack> findPopular(Collection<String> statuses, Pageable pageable);

  Page<EmoticonPack> findByStatusOrderByCreatedAtDescId(EmoticonPackStatus status, Pageable pageable);

  List<EmoticonPack> findByDefaultPackIsTrueAndStatusInOrderByCreatedAt(Collection<EmoticonPackStatus> statuses);

  List<EmoticonPack> findByMemberIdOrderByCreatedAtDescId(UUID memberId);

  Optional<EmoticonPack> findByIdAndMemberId(UUID id, UUID memberId);

  int countByMemberIdAndStatusNot(UUID memberId, EmoticonPackStatus status);

  long countByStatus(EmoticonPackStatus status);
}
