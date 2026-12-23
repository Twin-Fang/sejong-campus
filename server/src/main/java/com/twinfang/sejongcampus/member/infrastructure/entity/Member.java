package com.twinfang.sejongcampus.member.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.util.List;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Member extends BaseEntity {

  @Column(nullable = false, unique = true, updatable = false)
  private String studentId;

  @Column(nullable = false)
  private String name;

  private String department;

  private String grade;

  // PostgreSQL varchar 배열로 저장된다
  @Column(nullable = false)
  private List<String> interests = List.of();

  public Member(String studentId) {
    this.studentId = studentId;
  }

  public void updateProfile(String name, String department, String grade) {
    this.name = name;
    this.department = department;
    this.grade = grade;
  }

  public void updateInterests(List<String> interests) {
    this.interests = interests;
  }
}
