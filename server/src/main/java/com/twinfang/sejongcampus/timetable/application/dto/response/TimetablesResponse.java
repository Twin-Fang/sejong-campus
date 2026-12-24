package com.twinfang.sejongcampus.timetable.application.dto.response;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

// attending은 대표 시간표에서 지금 출석할 수 있는 수업이고, 없으면 null이다
// terms는 시간표를 짤 수 있는 학기다. 다음 학기부터 온다
public record TimetablesResponse(List<Term> terms, List<TimetableResponse> timetables, Attending attending) {

  // until부터는 출석할 수 없다
  public record Attending(String name, OffsetDateTime until) {
  }

  // main은 그 학기의 대표 시간표인지다. 수업 알림은 대표 시간표로만 보낸다
  // missingCount는 저장한 뒤 학교의 개설 강의에서 사라진 강의의 수다
  public record TimetableResponse(UUID id, int year, String termCode, String name, List<Lecture> lectures, int missingCount,
      boolean main) {
  }
}
