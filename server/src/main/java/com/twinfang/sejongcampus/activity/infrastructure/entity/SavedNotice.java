package com.twinfang.sejongcampus.activity.infrastructure.entity;

import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

// 저장은 on conflict 쿼리로만 만들므로 읽기 전용이다
@Entity
@Getter
@IdClass(SavedNoticeId.class)
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SavedNotice {

  @Id
  private UUID memberId;

  @Id
  @Column(name = "notice_id")
  private UUID noticeId;

  @ManyToOne(fetch = FetchType.LAZY)
  @JoinColumn(name = "notice_id", insertable = false, updatable = false)
  private Notice notice;

  private Instant savedAt;
}
