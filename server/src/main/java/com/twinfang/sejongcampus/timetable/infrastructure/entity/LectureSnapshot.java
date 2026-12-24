package com.twinfang.sejongcampus.timetable.infrastructure.entity;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.List;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

// 학교에서 마지막으로 받은 한 학기의 개설 강의
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LectureSnapshot {

  @Id
  private String term;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<Lecture> lectures;

  @Column(nullable = false)
  private Instant fetchedAt;

  public LectureSnapshot(Term term, List<Lecture> lectures) {
    this.term = idOf(term);
    this.lectures = lectures;
    this.fetchedAt = Instant.now();
  }

  // 예: 2026-20
  public static String idOf(Term term) {
    return term.year() + "-" + term.code();
  }
}
