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

  List<StoredFile> findByPurposeAndTargetIdInAndDeletedAtIsNullOrderBySortOrder(FilePurpose purpose, Collection<UUID> targetIds);

  long countByOwnerIdAndCreatedAtAfter(UUID ownerId, Instant after);

  // 회원을 지운 뒤에 부른다. 회원이 지워지면 owner_id가 비므로 탈퇴와 겹쳐 붙인 파일도 빠지지 않는다
  @Modifying
  @Query("UPDATE StoredFile file SET file.deletedAt = CURRENT_TIMESTAMP WHERE file.purpose = :purpose AND file.ownerId IS NULL AND file.deletedAt IS NULL")
  void deleteWithdrawn(FilePurpose purpose);

  // 쓰지 않은 파일을 지우는 일과 겹치지 않게 잠근다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("SELECT file FROM StoredFile file WHERE file.id IN :ids AND file.deletedAt IS NULL")
  List<StoredFile> findAllForAttach(Collection<UUID> ids);

  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("""
      SELECT file FROM StoredFile file
      WHERE file.purgedAt IS NULL AND (file.deletedAt IS NOT NULL OR (file.targetId IS NULL AND file.createdAt < :unusedBefore))
      ORDER BY file.createdAt
      """)
  List<StoredFile> findPurgeable(Instant unusedBefore, Limit limit);
}
