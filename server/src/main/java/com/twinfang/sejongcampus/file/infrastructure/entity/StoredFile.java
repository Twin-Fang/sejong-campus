package com.twinfang.sejongcampus.file.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.core.FileType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class StoredFile extends BaseEntity {

  @Column(updatable = false)
  private UUID ownerId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private FilePurpose purpose;

  @Column(nullable = false, updatable = false)
  private String storageKey;

  @Column(nullable = false)
  private String originalName;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private FileType fileType;

  @Column(nullable = false, updatable = false)
  private long sizeBytes;

  @JdbcTypeCode(SqlTypes.CHAR)
  @Column(nullable = false, updatable = false, length = 64)
  private String sha256;

  private UUID targetId;

  @Column(nullable = false)
  private int sortOrder;

  private Instant deletedAt;

  private Instant purgedAt;

  // 지운 글에 딸려 있어 저장소에서 지우지 않는다. 관리자만 본다
  @Column(nullable = false)
  private boolean kept;

  // 올린 족보 파일 안의 구매 코드에서 읽은 구매. 산 파일을 다시 올렸다는 뜻이다
  @Column(updatable = false)
  private UUID examPurchaseId;

  public StoredFile(UUID ownerId, FilePurpose purpose, String storageKey, String originalName, FileType fileType, long sizeBytes, String sha256) {
    this.ownerId = ownerId;
    this.purpose = purpose;
    this.storageKey = storageKey;
    this.originalName = originalName;
    this.fileType = fileType;
    this.sizeBytes = sizeBytes;
    this.sha256 = sha256;
  }

  public void markPurchased(UUID examPurchaseId) {
    this.examPurchaseId = examPurchaseId;
  }

  public void attach(UUID targetId, int sortOrder) {
    this.targetId = targetId;
    this.sortOrder = sortOrder;
  }

  public void delete() {
    if (deletedAt == null) {
      deletedAt = Instant.now();
    }
  }

  // 올린 회원이 탈퇴했으면 남기지 않는다
  public void deleteAndKeep() {
    delete();
    kept = ownerId != null;
  }

  // 파일 이름에 개인정보가 있을 수 있어 실제로 지울 때 함께 비운다
  public void purge() {
    delete();
    purgedAt = Instant.now();
    originalName = "";
  }
}
