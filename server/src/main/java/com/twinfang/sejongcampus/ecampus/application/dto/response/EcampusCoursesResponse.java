package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.academic.core.Term;
import java.time.Instant;
import java.util.List;

/** term은 오늘의 학기다. 과목은 교과, 비교과 순서이고 이름순이다 */
public record EcampusCoursesResponse(Term term, Instant checkedAt, List<EcampusCourseResponse> courses) {
}
