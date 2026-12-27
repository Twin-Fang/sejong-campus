package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.ecampus.core.CourseInfo;
import java.time.Instant;
import java.util.List;

/** term은 오늘의 학기다. 과목은 교과, 비교과 순서이고 이름순이다. hiddenInfo는 과목 이름 아래에 보이지 않을 정보다 */
public record EcampusCoursesResponse(Term term, Instant checkedAt, List<CourseInfo> hiddenInfo, List<EcampusCourseResponse> courses) {
}
