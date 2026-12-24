package com.twinfang.sejongcampus.coursereview.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseOverviewResponse;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.stream.Stream;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.CurriculumCourse;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 학교 교과과정에 적힌 과목 개요. 학과와 학수번호로 묻기 때문에 그 과목을 연 학과부터 찾는다
@Service
@RequiredArgsConstructor
public class CourseOverviewService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 수십 개 학과가 함께 여는 과목이 있어 묻는 학과 수를 제한한다
  private static final int MAX_DEPARTMENTS = 3;
  // 학교가 개요 자리에 "."이나 "트랙선택"만 적어 둔 과목이 있다
  private static final int MIN_LENGTH = 10;

  private final LectureReader lectureReader;
  private final SejongPublicData publicData;

  public CourseOverviewResponse getOverview(String courseNumber) {
    return new CourseOverviewResponse(getDepartmentCodes(courseNumber).stream()
        .limit(MAX_DEPARTMENTS)
        .flatMap(departmentCode -> publicData.curriculumCourses(departmentCode, courseNumber).stream())
        .filter(course -> courseNumber.equals(course.getCourseNumber()))
        .map(CurriculumCourse::getOverview)
        .filter(Objects::nonNull)
        .map(String::strip)
        .filter(overview -> overview.length() >= MIN_LENGTH)
        .findFirst().orElse(null));
  }

  // 한 학기에만 여는 과목이 많아 이번 학기에 없으면 지난 정규 학기에서 찾는다
  private List<String> getDepartmentCodes(String courseNumber) {
    LocalDate today = LocalDate.now(SEOUL);
    return Stream.of(today, today.minusMonths(6))
        .map(date -> getDepartmentCodes(Term.at(date), courseNumber))
        .filter(codes -> !codes.isEmpty())
        .findFirst().orElse(List.of());
  }

  // 이름이 바뀐 학과는 옛 코드의 교과과정이 비어 있어 나중에 생긴 코드부터 묻는다. key는 학수번호-분반-학과코드다
  private List<String> getDepartmentCodes(Term term, String courseNumber) {
    return lectureReader.getLectures(term).stream()
        .filter(lecture -> lecture.courseNumber().equals(courseNumber))
        .map(Lecture::key)
        .map(key -> key.substring(key.lastIndexOf('-') + 1))
        .distinct().sorted(Comparator.reverseOrder()).toList();
  }
}
