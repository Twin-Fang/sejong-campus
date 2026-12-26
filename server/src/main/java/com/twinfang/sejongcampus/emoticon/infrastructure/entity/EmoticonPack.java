package com.twinfang.sejongcampus.emoticon.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Version;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class EmoticonPack extends BaseEntity {

  private static final String WITHDRAWN_MAKER = "탈퇴한 학생";

  // 관리자가 만들었거나 만든 학생이 탈퇴했으면 null이다
  @Column(updatable = false)
  private UUID memberId;

  @Column(nullable = false)
  private String name;

  @Column(nullable = false)
  private String summary;

  @Column(nullable = false)
  private String maker;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private EmoticonPackStatus status;

  @Column(nullable = false)
  private boolean defaultPack;

  private String rejectReason;

  private Instant agreedAt;

  private Instant publishedAt;

  private Instant handledAt;

  // 만든 학생이 직접 내렸으면 null이다
  private String handledBy;

  // 관리자가 본 뒤에 신청 내용이 바뀌면 승인되지 않게 한다. 그림만 바꿔도 agreedAt이나 handledAt이 바뀌어 올라간다
  @Version
  private long version;

  /** 학생의 신청 */
  public static EmoticonPack applied(UUID memberId, String name, String summary, String maker) {
    EmoticonPack pack = new EmoticonPack();
    pack.memberId = memberId;
    pack.apply(name, summary, maker);
    return pack;
  }

  /** 관리자가 만들어 바로 공개한다 */
  public static EmoticonPack official(String name, String summary, String maker, boolean defaultPack, String adminName) {
    EmoticonPack pack = new EmoticonPack();
    pack.edit(name, summary, maker, defaultPack);
    pack.handle(EmoticonPackStatus.APPROVED, null, adminName);
    return pack;
  }

  public void apply(String name, String summary, String maker) {
    edit(name, summary, maker, defaultPack);
    this.status = EmoticonPackStatus.PENDING;
    this.rejectReason = null;
    this.agreedAt = Instant.now();
  }

  public void editByAdmin(String name, String summary, String maker, boolean defaultPack, String adminName) {
    edit(name, summary, maker, defaultPack);
    markHandled(adminName);
  }

  public void handle(EmoticonPackStatus status, String rejectReason, String adminName) {
    this.status = status;
    this.rejectReason = status == EmoticonPackStatus.REJECTED ? rejectReason : null;
    if (status == EmoticonPackStatus.APPROVED && publishedAt == null) {
      publishedAt = Instant.now();
    }
    markHandled(adminName);
  }

  /** 만든 학생이 내린다 */
  public void close() {
    if (status == EmoticonPackStatus.APPROVED) {
      status = EmoticonPackStatus.CLOSED;
      markHandled(null);
    }
  }

  public void clearMaker() {
    maker = WITHDRAWN_MAKER;
  }

  public boolean isPublished() {
    return publishedAt != null;
  }

  private void edit(String name, String summary, String maker, boolean defaultPack) {
    this.name = name;
    this.summary = summary;
    this.maker = maker;
    this.defaultPack = defaultPack;
  }

  private void markHandled(String adminName) {
    handledAt = Instant.now();
    handledBy = adminName;
  }
}
