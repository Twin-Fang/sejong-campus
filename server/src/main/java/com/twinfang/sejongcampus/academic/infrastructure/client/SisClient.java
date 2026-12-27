package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import com.twinfang.sejongcampus.academic.core.AcademicData.CurrentCourse;
import com.twinfang.sejongcampus.academic.core.AcademicData.Slot;
import com.twinfang.sejongcampus.academic.core.AcademicData.Summary;
import com.twinfang.sejongcampus.academic.core.Graduation;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

// 학사정보시스템의 기이수성적조회, 수강내역조회, 졸업요건자가진단 화면을 읽는다. 쓰지 않는 개인정보는 옮기지 않는다
@Slf4j
@Component
@RequiredArgsConstructor
public class SisClient {

  // 예: 월수09:00-10:30(교수/건물101)
  private static final Pattern SLOT = Pattern.compile(
      "([월화수목금토일]+)(\\d{1,2}:\\d{2})-(\\d{1,2}:\\d{2})(?:\\(([^/]*)/([^)]*)\\))?");

  private final GraduationReader graduationReader;
  private final SisSessionStore sisSessionStore;

  public AcademicData getAcademicData(String studentId, String password, Term currentTerm) {
    // 강의실 예약이 이어서 쓰도록 접속을 닫지 않고 남긴다
    SisSession session = sisSessionStore.connect(studentId, password);
    JsonNode grades = searchGrades(session);
    return new AcademicData(
        toSummary(grades.path("dl_summary").path(0)),
        grades.path("dl_main").valueStream().map(this::toCompletedCourse).toList(),
        currentTerm,
        searchCourses(session, currentTerm).map(this::toCurrentCourse).toList(),
        getGraduation(session));
  }

  // 성적이 있는 학기와 이번 학기. 최근 학기부터 준다
  public List<Term> getTakenTerms(SisSession session, Term currentTerm) {
    return Stream.concat(Stream.of(currentTerm),
            searchGrades(session).path("dl_main").valueStream().map(this::toCompletedCourse).map(CompletedCourse::term))
        .collect(Collectors.toCollection(() -> new TreeSet<Term>(Comparator.reverseOrder()))).stream().toList();
  }

  // 그 학기에 들은 강의의 학수번호-분반-학과 코드. 공개 개설 강의의 key와 같다
  public List<String> getLectureKeys(SisSession session, Term term) {
    return searchCourses(session, term)
        .map(row -> String.join("-", text(row, "CURI_NO"), text(row, "CLASS"), text(row, "DEPT_CD")))
        .distinct().toList();
  }

  private JsonNode searchGrades(SisSession session) {
    return session.search("sug", "SugRecordQ", Map.of(
        "YEAR", "", "SMT_CD", "", "RECORD_YN", "Y", "STUDENT_NM", "", "YEAR_SMT", ""));
  }

  private Stream<JsonNode> searchCourses(SisSession session, Term term) {
    String year = String.valueOf(term.year());
    return session.search("sue", "SueReqLesnQ", Map.of(
            "YEAR_SMT", year + term.code(), "YEAR", year, "SMT_CD", term.code(), "SMT_CD_NM", term.name(),
            "REQ_LOG_CD", "", "CDT", "", "CNT", ""))
        .path("dl_main").valueStream()
        .filter(row -> !"Y".equals(text(row, "CANCEL_YN")));
  }

  // 졸업생처럼 이 화면이 없는 학생도 있다. 졸업 요건을 못 받아도 성적은 쓴다
  private Graduation getGraduation(SisSession session) {
    try {
      return graduationReader.read(session);
    } catch (CustomException e) {
      // 요청이 밀려 보내지 못했다. 비워 두면 전에 받은 졸업 요건을 덮는다
      throw e;
    } catch (RuntimeException e) {
      log.warn("졸업 요건을 받지 못했습니다: {}", e.getClass().getSimpleName());
      return null;
    }
  }

  private Summary toSummary(JsonNode row) {
    return new Summary(number(row, "AVG_MRKS"), number(row, "MAJ_AVG_MRKS"),
        number(row, "APP_CDT"), number(row, "MAJ_TOT"), number(row, "CUL_TOT"));
  }

  private CompletedCourse toCompletedCourse(JsonNode row) {
    return new CompletedCourse(
        new Term(Integer.parseInt(text(row, "YEAR")), text(row, "SMT_CD"), text(row, "SMT_CD_NM")),
        text(row, "CURI_NO"), text(row, "CURI_NM"), text(row, "CURI_TYPE_CD_NM"), text(row, "SLT_DOMAIN_CD_NM"),
        number(row, "CDT"), text(row, "GRADE"), number(row, "MRKS"));
  }

  private CurrentCourse toCurrentCourse(JsonNode row) {
    return new CurrentCourse(text(row, "CURI_NO"), text(row, "CLASS"), text(row, "CURI_NM"), text(row, "CURI_TYPE_CD_NM"),
        number(row, "CDT"), toSlots(text(row, "TIME_ALL")));
  }

  private List<Slot> toSlots(String times) {
    return SLOT.matcher(times).results()
        .flatMap(match -> Stream.of(match.group(1).split(""))
            .map(day -> new Slot(day, toTime(match.group(2)), toTime(match.group(3)), match.group(4), match.group(5))))
        .toList();
  }

  private String toTime(String value) {
    return value.length() == 4 ? "0" + value : value;
  }

  private String text(JsonNode row, String field) {
    return row.path(field).asString("").strip();
  }

  private BigDecimal number(JsonNode row, String field) {
    String value = text(row, field);
    return value.isEmpty() ? null : new BigDecimal(value);
  }
}
