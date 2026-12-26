package com.twinfang.sejongcampus.emoticon.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Emoticon extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID packId;

  // 화면 낭독기가 읽는 짧은 이름
  @Column(nullable = false)
  private String name;

  @Column(nullable = false)
  private int sortOrder;

  private Instant removedAt;

  public Emoticon(UUID packId, String name, int sortOrder) {
    this.packId = packId;
    change(name, sortOrder);
  }

  public void change(String name, int sortOrder) {
    this.name = name;
    this.sortOrder = sortOrder;
  }

  public void remove() {
    this.removedAt = Instant.now();
  }
}
