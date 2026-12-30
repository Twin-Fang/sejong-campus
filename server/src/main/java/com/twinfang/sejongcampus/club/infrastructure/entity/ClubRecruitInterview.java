package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.RecruitInterviewRequest;
import com.twinfang.sejongcampus.club.core.InterviewWindow;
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

/** 모집 글 하나의 면접. 운영진이 열면 생긴다 */
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubRecruitInterview {

  @Id
  private UUID postId;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<InterviewWindow> windows;

  // 한 번에 걸리는 시간(분)
  private int minutes;

  // 같은 시간에 보는 인원
  private int capacity;

  @Column(nullable = false)
  private String place;

  @Column(nullable = false)
  private Instant answerUntil;

  public ClubRecruitInterview(UUID postId, RecruitInterviewRequest request) {
    this.postId = postId;
    update(request);
  }

  public void update(RecruitInterviewRequest request) {
    this.windows = request.windows();
    this.minutes = request.minutes();
    this.capacity = request.capacity();
    this.place = request.place();
    this.answerUntil = request.answerUntil();
  }

  public List<Instant> getSlots() {
    return RecruitInterviewRequest.slotsOf(windows, minutes);
  }

  public boolean isAnswerOpen() {
    return answerUntil.isAfter(Instant.now());
  }
}
