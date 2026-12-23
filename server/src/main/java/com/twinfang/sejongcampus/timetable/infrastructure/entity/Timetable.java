package com.twinfang.sejongcampus.timetable.infrastructure.entity;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Timetable extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  @Column(nullable = false, updatable = false)
  private int year;

  @Column(nullable = false, updatable = false)
  private String termCode;

  @Column(nullable = false)
  private String name;

  // 강의의 시간과 교수는 바뀔 수 있어 저장하지 않고 볼 때마다 개설 강의에서 찾는다
  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<String> lectureKeys;

  public Timetable(UUID memberId, Term term, String name, List<String> lectureKeys) {
    this.memberId = memberId;
    this.year = term.year();
    this.termCode = term.code();
    this.name = name;
    this.lectureKeys = lectureKeys;
  }

  public void update(String name, List<String> lectureKeys) {
    this.name = name;
    this.lectureKeys = lectureKeys;
  }

  public boolean isFor(Term term) {
    return year == term.year() && termCode.equals(term.code());
  }
}
