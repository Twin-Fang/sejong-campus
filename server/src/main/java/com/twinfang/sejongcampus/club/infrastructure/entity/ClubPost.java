package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.DynamicUpdate;
import org.hibernate.annotations.SQLRestriction;

/** 모집 글과 소식. 소식의 시작하는 날은 행사가 열리는 날이고 없을 수 있다 */
// 다른 관리자가 숨기는 것과 겹쳐도 지운 표시를 덮어쓰지 않게 바뀐 칸만 저장한다
@DynamicUpdate
@SQLRestriction("deleted_at IS NULL")
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubPost extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID clubId;

  // 탈퇴하면 비어 있다
  @Column(updatable = false)
  private UUID memberId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private ClubPostType type;

  @Column(nullable = false)
  private String title;

  @Column(nullable = false)
  private String content;

  private LocalDate startsOn;

  private LocalDate endsOn;

  private String target;

  private String applyMethod;

  private String linkUrl;

  private Instant hiddenAt;

  private String hiddenBy;

  private Instant deletedAt;

  public ClubPost(UUID clubId, UUID memberId, ClubPostRequest request) {
    this.clubId = clubId;
    this.memberId = memberId;
    this.type = request.type();
    update(request);
  }

  public void update(ClubPostRequest request) {
    this.title = request.title();
    this.content = request.content();
    this.startsOn = request.startsOn();
    this.endsOn = request.endsOn();
    this.target = request.target();
    this.applyMethod = request.applyMethod();
    this.linkUrl = request.linkUrl();
  }

  public void delete() {
    this.deletedAt = Instant.now();
  }

  public void changeHidden(boolean hidden, String adminName) {
    this.hiddenAt = hidden ? Instant.now() : null;
    this.hiddenBy = hidden ? adminName : null;
  }
}
