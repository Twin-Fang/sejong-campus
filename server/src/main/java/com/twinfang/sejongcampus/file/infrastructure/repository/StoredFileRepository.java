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
import org.springframework.data.jpa.repository.Query;

public interface StoredFileRepository extends JpaRepository<StoredFile, UUID> {

  Optional<StoredFile> findByStorageKeyAndDeletedAtIsNull(String storageKey);

  Optional<StoredFile> findByIdAndOwnerIdAndDeletedAtIsNull(UUID id, UUID ownerId);

  List<StoredFile> findByPurposeAndTargetIdInAndDeletedAtIsNullOrderBySortOrder(FilePurpose purpose, Collection<UUID> targetIds);

  long countByOwnerIdAndCreatedAtAfter(UUID ownerId, Instant after);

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
