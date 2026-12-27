package com.twinfang.sejongcampus.coursereview.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 학교에서 받은 수강 내역에 있는 과목. 강의평과 족보가 함께 쓴다
@Service
@RequiredArgsConstructor
public class TakenCourseService {

  private final AcademicService academicService;
  private final LectureReader lectureReader;

  public record Taken(String name, Term term) {

    public String termName() {
      return term.year() + "년 " + term.name();
    }
  }

  public boolean isReceived(UUID memberId) {
    return academicService.getAcademic(memberId).result() != null;
  }

  // 지금 듣는 과목과 최근 학기부터 넣는다. 다시 들은 과목은 최근 학기만 남는다
  public Map<String, Taken> findAll(UUID memberId) {
    AcademicResponse.Result result = academicService.getAcademic(memberId).result();
    Map<String, Taken> taken = new LinkedHashMap<>();
    if (result != null) {
      Stream.concat(
          result.currentCourses().stream().map(course -> Map.entry(course.courseNumber(), new Taken(course.name(), result.currentTerm()))),
          result.semesters().stream().flatMap(semester -> semester.courses().stream()
              .map(course -> Map.entry(course.courseNumber(), new Taken(course.name(), course.term())))))
          .forEach(entry -> taken.putIfAbsent(entry.getKey(), entry.getValue()));
    }
    return taken;
  }

  // 이번 학기와 수강 내역이 있는 학기. 최근 학기부터 준다
  public List<Term> findTerms(UUID memberId) {
    AcademicResponse.Result result = academicService.getAcademic(memberId).result();
    if (result == null) {
      return List.of();
    }
    TreeSet<Term> terms = new TreeSet<>(result.semesters().stream().map(AcademicResponse.Semester::term).toList());
    terms.add(result.currentTerm());
    return List.copyOf(terms.descendingSet());
  }

  public Taken require(UUID memberId, String courseNumber) {
    Taken taken = findAll(memberId).get(courseNumber);
    if (taken == null) {
      throw new CustomException(ErrorCode.COURSE_NOT_TAKEN);
    }
    return taken;
  }

  // 이수 내역에는 교수가 없어서 그 학기에 열린 분반의 교수 가운데 고르게 한다. 학교에서 받지 못하면 비어 있다
  public List<String> getInstructors(UUID memberId, String courseNumber) {
    return lectureReader.getLectures(require(memberId, courseNumber).term()).stream()
        .filter(lecture -> lecture.courseNumber().equals(courseNumber))
        .map(Lecture::instructor)
        .filter(instructor -> !instructor.isBlank())
        .distinct().sorted().toList();
  }

  public void checkInstructor(UUID memberId, String courseNumber, String instructor) {
    List<String> instructors = getInstructors(memberId, courseNumber);
    if (!instructors.isEmpty() && !instructors.contains(instructor.strip())) {
      throw new CustomException(ErrorCode.INVALID_INSTRUCTOR);
    }
  }
}
