package com.twinfang.sejongcampus.file.infrastructure.repository;

import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface StoredFileRepository extends JpaRepository<StoredFile, UUID> {

  Optional<StoredFile> findByStorageKeyAndDeletedAtIsNull(String storageKey);

  Optional<StoredFile> findByIdAndOwnerIdAndDeletedAtIsNull(UUID id, UUID ownerId);

  Optional<StoredFile> findByIdAndPurposeAndTargetIdIsNotNullAndDeletedAtIsNull(UUID id, FilePurpose purpose);

  List<StoredFile> findByPurposeAndTargetIdInAndDeletedAtIsNullOrderBySortOrder(FilePurpose purpose, Collection<UUID> targetIds);

  List<StoredFile> findByTargetIdInAndKeptIsTrueAndPurgedAtIsNullOrderBySortOrder(Collection<UUID> targetIds);

  Optional<StoredFile> findByIdAndKeptIsTrueAndPurgedAtIsNull(UUID id);

  long countByOwnerIdAndPurposeAndCreatedAtAfter(UUID ownerId, FilePurpose purpose, Instant after);

  long countByOwnerIdAndPurposeNotAndCreatedAtAfter(UUID ownerId, FilePurpose purpose, Instant after);

  // 회원을 지운 뒤에 부른다. 회원이 지워지면 owner_id가 비므로 탈퇴와 겹쳐 붙인 파일도 빠지지 않는다.
  // 단체의 이름으로 올린 글과 스토리의 사진은 남긴다
  @Modifying
  @Query(value = """
      UPDATE stored_file f SET deleted_at = now() WHERE f.purpose = :#{#purpose.name()} AND f.owner_id IS NULL AND f.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM feed_post p WHERE p.id = f.target_id AND p.account_id IS NOT NULL)
        AND NOT EXISTS (SELECT 1 FROM story s WHERE s.id = f.target_id AND s.account_id IS NOT NULL)""", nativeQuery = true)
  void deleteWithdrawn(FilePurpose purpose);

  // 관리자가 지운 것의 파일. 학생이 먼저 지워 남겨 둔 파일도 저장소에서 지우게 한다
  @Modifying
  @Query("UPDATE StoredFile file SET file.kept = FALSE, file.deletedAt = coalesce(file.deletedAt, CURRENT_TIMESTAMP) WHERE file.targetId = :targetId")
  void deleteForGood(UUID targetId);

  // 회원과 그 회원이 지운 글을 지운 뒤에 부른다. 동아리 글은 다른 운영진이 사진을 바꿨을 수 있어 글이 사라졌는지도 본다
  @Modifying
  @Query(value = """
      UPDATE stored_file f SET kept = FALSE
      WHERE f.kept AND (f.owner_id IS NULL
        OR (f.purpose = 'CLUB_POST_IMAGE' AND NOT EXISTS (SELECT 1 FROM club_post p WHERE p.id = f.target_id)))""", nativeQuery = true)
  void releaseWithdrawn();

  // 쓰지 않은 파일을 지우는 일과 겹치지 않게 잠근다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("SELECT file FROM StoredFile file WHERE file.id IN :ids AND file.deletedAt IS NULL")
  List<StoredFile> findAllForAttach(Collection<UUID> ids);

  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("""
      SELECT file FROM StoredFile file
      WHERE file.purgedAt IS NULL AND file.kept = FALSE AND (file.deletedAt IS NOT NULL OR (file.targetId IS NULL AND file.createdAt < :unusedBefore))
      ORDER BY file.createdAt
      """)
  List<StoredFile> findPurgeable(Instant unusedBefore, Limit limit);
}
