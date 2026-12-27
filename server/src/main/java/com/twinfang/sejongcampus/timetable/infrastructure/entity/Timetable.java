package com.twinfang.sejongcampus.timetable.infrastructure.entity;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.util.List;
import java.util.Optional;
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

  // 학생이 대표로 고른 것. 한 학기에 하나만 남게 TimetableRepository.changeMain으로만 바꾼다
  @Column(name = "is_main", nullable = false, insertable = false, updatable = false)
  private boolean main;

  // 학교의 수강 내역에서 가져온 것. 학기마다 하나다
  @Column(nullable = false, updatable = false)
  private boolean imported;

  public Timetable(UUID memberId, Term term, String name, List<String> lectureKeys, boolean imported) {
    this.memberId = memberId;
    this.year = term.year();
    this.termCode = term.code();
    this.name = name;
    this.lectureKeys = lectureKeys;
    this.imported = imported;
  }

  public void update(String name, List<String> lectureKeys) {
    this.name = name;
    this.lectureKeys = lectureKeys;
  }

  /** 한 학생의 한 학기 시간표를 만든 순서로 받아 대표를 고른다. 학생이 고르지 않았으면 처음 만든 것이다 */
  public static Optional<Timetable> findMain(List<Timetable> timetables) {
    return timetables.stream().filter(Timetable::isMain).findFirst().or(() -> timetables.stream().findFirst());
  }

  public boolean isFor(Term term) {
    return year == term.year() && termCode.equals(term.code());
  }
}
