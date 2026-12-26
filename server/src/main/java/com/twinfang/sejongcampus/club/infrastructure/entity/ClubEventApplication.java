package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

/** 행사에 낸 참석 신청서. 사진의 답은 파일의 id다 */
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubEventApplication {

  @Id
  private UUID id;

  @Column(nullable = false, updatable = false)
  private UUID eventId;

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<RecruitAnswer> answers;

  @Column(nullable = false, updatable = false)
  private Instant submittedAt;

  public ClubEventApplication(UUID id, UUID eventId, UUID memberId, List<RecruitAnswer> answers) {
    this.id = id;
    this.eventId = eventId;
    this.memberId = memberId;
    this.answers = answers;
    this.submittedAt = Instant.now();
  }

  public void changeAnswers(List<RecruitAnswer> answers) {
    this.answers = answers;
  }
}
