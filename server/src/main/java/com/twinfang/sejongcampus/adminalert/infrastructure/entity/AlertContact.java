package com.twinfang.sejongcampus.adminalert.infrastructure.entity;

import com.twinfang.sejongcampus.adminalert.application.dto.request.AlertContactRequest;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 관리자 알림을 받는 사람. 메일과 학번은 하나만 있어도 되고, 없으면 빈 글자다 */
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AlertContact extends BaseEntity {

  @Column(nullable = false)
  private String name;

  @Column(nullable = false)
  private String email;

  @Column(nullable = false)
  private String studentId;

  @Column(nullable = false)
  private boolean mailEnabled;

  @Column(nullable = false)
  private boolean pushEnabled;

  public AlertContact(AlertContactRequest request) {
    update(request);
  }

  public void update(AlertContactRequest request) {
    this.name = request.name().strip();
    this.email = request.email().strip();
    this.studentId = request.studentId().strip();
    this.mailEnabled = request.mailEnabled();
    this.pushEnabled = request.pushEnabled();
  }
}
