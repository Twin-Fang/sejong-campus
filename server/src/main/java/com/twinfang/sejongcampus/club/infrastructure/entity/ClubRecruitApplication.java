package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

/** 모집 글에 낸 지원서. 운영진이 정할 때도 updatedAt이 바뀌므로 지원자에게는 submittedAt만 준다 */
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubRecruitApplication extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID postId;

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<RecruitAnswer> answers;

  @Column(nullable = false)
  private Instant submittedAt;

  @Enumerated(EnumType.STRING)
  private RecruitDecision decision;

  private String memo;

  private Instant resultSentAt;

  public ClubRecruitApplication(UUID postId, UUID memberId, List<RecruitAnswer> answers) {
    this.postId = postId;
    this.memberId = memberId;
    submit(answers);
  }

  public void submit(List<RecruitAnswer> answers) {
    this.answers = answers;
    this.submittedAt = Instant.now();
  }

  public void decide(RecruitDecision decision) {
    this.decision = decision;
  }

  public void changeMemo(String memo) {
    this.memo = memo;
  }

  public void sendResult() {
    this.resultSentAt = Instant.now();
  }

  public boolean isResultSent() {
    return resultSentAt != null;
  }

  /** 결과를 보내기 전에는 정했어도 null이다 */
  public RecruitDecision getSentResult() {
    return isResultSent() ? decision : null;
  }
}
