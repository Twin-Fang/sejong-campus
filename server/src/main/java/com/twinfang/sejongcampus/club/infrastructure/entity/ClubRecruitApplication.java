package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.club.core.RecruitProcess;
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

  // 결과와 함께 보낸 말. 서류 결과를 보낸 뒤 최종 결과를 보내면 최종 것으로 바뀐다
  private String resultMessage;

  // 서류에 합격했다고 알린 때. decision은 그 뒤로 최종 결과다
  private Instant documentPassedAt;

  private Instant withdrawnAt;

  // 답하기 전이면 null, 맞는 시간이 없으면 빈 목록이다
  @JdbcTypeCode(SqlTypes.JSON)
  private List<Instant> availableSlots;

  private String availabilityNote;

  private Instant interviewAt;

  private Instant interviewSentAt;

  private String changeReason;

  private Instant changeKeptAt;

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

  public void sendResult(String message) {
    this.resultSentAt = Instant.now();
    this.resultMessage = message;
  }

  /** 서류 합격을 알린다. 최종 결과를 다시 정하도록 비운다 */
  public void passDocument(String message) {
    this.documentPassedAt = Instant.now();
    this.resultMessage = message;
    this.decision = null;
  }

  public void withdraw() {
    this.withdrawnAt = Instant.now();
    this.decision = null;
    this.interviewAt = null;
    this.interviewSentAt = null;
    this.changeReason = null;
    this.changeKeptAt = null;
  }

  /** 아직 결과를 기다리는 지원서인지 */
  public boolean isActive() {
    return withdrawnAt == null && !isResultSent();
  }

  /** 면접을 볼 차례인지 */
  public boolean isInterviewee(RecruitProcess process) {
    return isActive() && (process == RecruitProcess.INTERVIEW || process == RecruitProcess.DOCUMENT_INTERVIEW && documentPassedAt != null);
  }

  public void answer(List<Instant> slots, String note) {
    this.availableSlots = slots;
    this.availabilityNote = note;
  }

  /** 운영진이 정한 시간. 알리기 전에는 지원자에게 보이지 않는다 */
  public void planInterview(Instant at) {
    this.interviewAt = at;
  }

  public void sendInterview() {
    this.interviewSentAt = Instant.now();
    this.changeReason = null;
    this.changeKeptAt = null;
  }

  public void askChange(String reason) {
    this.changeReason = reason;
    this.changeKeptAt = null;
  }

  public void keepInterview() {
    this.changeKeptAt = Instant.now();
  }

  public boolean isChangeWaiting() {
    return changeReason != null && changeKeptAt == null;
  }

  public boolean isResultSent() {
    return resultSentAt != null;
  }

  /** 결과를 보내기 전에는 정했어도 null이다 */
  public RecruitDecision getSentResult() {
    return isResultSent() ? decision : null;
  }
}
