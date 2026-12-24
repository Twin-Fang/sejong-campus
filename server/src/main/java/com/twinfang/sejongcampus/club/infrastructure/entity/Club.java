package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.ClubBasicsRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubIntroductionRequest;
import com.twinfang.sejongcampus.club.core.ClubDivision;
import com.twinfang.sejongcampus.club.core.ClubKind;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.LocalDate;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Club extends BaseEntity {

  @Column(nullable = false)
  private String name;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ClubDivision division;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ClubKind kind;

  @Column(nullable = false)
  private String activity;

  private String room;

  private String summary;

  private String description;

  private String meeting;

  private String fee;

  private String channelUrl;

  // 학교 페이지에서 옮긴 동아리만 출처와 확인한 날이 있다
  private String sourceUrl;

  private LocalDate checkedOn;

  public Club(ClubBasicsRequest request) {
    changeBasics(request);
  }

  public void changeBasics(ClubBasicsRequest request) {
    this.name = request.name();
    this.division = request.division();
    this.kind = request.kind();
    this.activity = request.activity();
    this.room = request.room();
  }

  public void introduce(ClubIntroductionRequest request) {
    this.summary = request.summary();
    this.description = request.description();
    this.meeting = request.meeting();
    this.fee = request.fee();
    this.channelUrl = request.channelUrl();
  }
}
