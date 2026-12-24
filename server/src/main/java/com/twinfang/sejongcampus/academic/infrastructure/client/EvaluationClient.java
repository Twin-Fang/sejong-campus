package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession.Screen;
import com.twinfang.sejongcampus.evaluation.core.EvaluationCourse;
import com.twinfang.sejongcampus.evaluation.core.EvaluationCourse.OpinionState;
import com.twinfang.sejongcampus.evaluation.core.EvaluationCourse.Survey;
import com.twinfang.sejongcampus.evaluation.core.EvaluationTerm;
import com.twinfang.sejongcampus.evaluation.core.SurveyForm;
import com.twinfang.sejongcampus.evaluation.core.SurveyForm.Option;
import com.twinfang.sejongcampus.evaluation.core.SurveyForm.Question;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.node.ObjectNode;

// 학사정보시스템의 강의평가 화면. 응답에 성적이 섞여 있어 쓰는 항목만 옮긴다
@Slf4j
@Component
public class EvaluationClient {

  private static final String PATH = "/sch/sch/sug/SugQuesManOfStudentE/";
  private static final Pattern DATE = Pattern.compile("\\d{4}-\\d{2}-\\d{2}");
  private static final List<String> COURSE_FIELDS = List.of(
      "ORGN_CLSF_CD", "QUES_SEQ", "CURI_NO", "CLASS", "EMP_NO", "TEACHER_VAL_CD", "RESPONSE_YN");

  // 한 번 열어 읽은 강의평가 화면. surveys는 dl_curi, grades는 당학기성적조회의 과목이다
  public record Opened(Screen screen, Map<String, String> search, EvaluationTerm evaluation, List<JsonNode> surveys, List<JsonNode> grades) {
  }

  // 의견 게시판 주소에 넣는 과목 값
  record BoardCourse(String year, String term, String organization, String department, String courseNumber, String section) {
  }

  public Opened open(SisSession session) {
    Screen screen = session.open("sug", "SugQuesManOfStudentE");
    String scheduleGroup = text(session.getStudent(screen), "CORS_SCHE_GRP_CD");
    Map<String, String> search = new HashMap<>(Map.of("CORS_SCHE_GRP_CD", scheduleGroup, "YEAR", "", "SMT_CD", "", "SMT_CD_NM", "",
        "SELF_SERV_TIME", "", "SELF_SERV_YN", "", "YEAR_SMT", ""));
    JsonNode current = session.search(screen, "doSetyearsmt", search, Map.of()).path("dl_code_setYearSmt").path(0);
    if (current.isMissingNode()) {
      return closed(screen, search, null, List.of());
    }
    Term term = new Term(Integer.parseInt(text(current, "YEAR")), text(current, "SMT_CD"), text(current, "SMT_CD_NM"));
    search.putAll(Map.of("YEAR", text(current, "YEAR"), "SMT_CD", term.code(), "SMT_CD_NM", term.name()));
    JsonNode period = session.search(screen, "doSelfserv", search, Map.of()).path("dl_code_selfServ").path(0);
    search.putAll(Map.of("SELF_SERV_TIME", text(period, "SELF_SERV_TIME"), "SELF_SERV_YN", text(period, "VALID_YN")));
    List<LocalDate> dates = DATE.matcher(text(period, "SELF_SERV_TIME")).results().map(match -> LocalDate.parse(match.group())).toList();
    // 학교 화면은 기간이고, 그 기간이 고른 학기의 것일 때만 저장을 연다
    if (!"Y".equals(text(period, "VALID_YN")) || !text(current, "YEAR").equals(text(period, "YEAR"))
        || !term.code().equals(text(period, "SMT_CD"))) {
      return closed(screen, search, term, dates);
    }
    List<JsonNode> surveys = rows(session.search(screen, "doCuriselect", search, Map.of()), "dl_curi");
    List<JsonNode> grades = readGrades(session, term, scheduleGroup);
    return new Opened(screen, search, new EvaluationTerm(true, term, first(dates), last(dates), toCourses(surveys, grades)), surveys, grades);
  }

  public SurveyForm readForm(SisSession session, Opened opened, String courseNumber, String section, String instructor) {
    JsonNode sheet = readSheet(session, opened, findSurvey(opened, courseNumber, section, instructor));
    List<JsonNode> choices = readChoices(session, opened);
    return new SurveyForm(instructor,
        rows(sheet, "dl_sub").stream().map(row -> new Question(row.path("QUES_NO").asInt(), text(row, "QUES_NM"),
            choices.stream().filter(choice -> text(choice, "QUES_RESP_CD").equals(text(row, "QUES_RESP_CD")))
                .sorted(Comparator.comparingInt((JsonNode choice) -> choice.path("RESP_NO").asInt()).reversed())
                .map(choice -> new Option(text(choice, "RESP_INFO"), text(choice, "RESP_NM"))).toList())).toList(),
        rows(sheet, "dl_sub2").stream().map(row -> text(row, "QUES_NM")).toList());
  }

  // answers는 문항 번호마다 고른 보기다. 저장하면 학교에서 고칠 수 없다
  public void save(SisSession session, Opened opened, String courseNumber, String section, String instructor,
      Map<Integer, String> answers, List<String> written) {
    JsonNode survey = findSurvey(opened, courseNumber, section, instructor);
    List<JsonNode> choices = readChoices(session, opened);
    List<JsonNode> filled = new ArrayList<>();
    for (JsonNode row : rows(readSheet(session, opened, survey), "dl_sub")) {
      JsonNode choice = choices.stream()
          .filter(it -> text(it, "QUES_RESP_CD").equals(text(row, "QUES_RESP_CD")))
          .filter(it -> text(it, "RESP_INFO").equals(answers.get(row.path("QUES_NO").asInt())))
          .findFirst().orElseThrow(() -> new IllegalArgumentException("문항과 답이 맞지 않습니다"));
      ObjectNode answer = ((ObjectNode) row).deepCopy();
      answer.set("RESP_INFO", choice.path("RESP_INFO"));
      answer.set("RESP_NO", choice.path("RESP_NO"));
      answer.set("SCO", choice.path("SCO"));
      answer.put("RESPONSE_YN", "Y");
      // 학교 화면이 고친 줄에 붙이는 표시
      answer.put("rowStatus", "U");
      filled.add(answer);
    }
    Map<String, String> search = toSheetSearch(session, opened, survey);
    for (int i = 0; i < written.size(); i++) {
      search.put("REMARK" + (i + 1), written.get(i));
    }
    session.request(PATH + "doSave.do", opened.screen().params(), Map.of("dm_searchSub", search, "dl_sub", filled));
  }

  BoardCourse findBoardCourse(Opened opened, String courseNumber, String section) {
    JsonNode row = opened.grades().stream().filter(it -> isCourse(it, courseNumber, section)).findFirst().orElseThrow();
    return new BoardCourse(text(row, "YEAR"), text(row, "SMT_CD"), text(row, "ORGN_CLSF_CD"), text(row, "DEPT_CD"), courseNumber, section);
  }

  private Opened closed(Screen screen, Map<String, String> search, Term term, List<LocalDate> dates) {
    return new Opened(screen, search, new EvaluationTerm(false, term, first(dates), last(dates), List.of()), List.of(), List.of());
  }

  // 강의의견을 냈는지는 당학기성적조회에만 있다. 여기서 못 읽어도 강의평가는 할 수 있다
  private List<JsonNode> readGrades(SisSession session, Term term, String scheduleGroup) {
    try {
      return rows(session.search(session.open("sug", "SugRecordNowQ"), "doList", Map.of(
          "YEAR", String.valueOf(term.year()), "SMT_CD", term.code(), "STUDENT_NM", "",
          "CORS_SCHE_GRP_CD", scheduleGroup, "KEY_RECORD_YN", "Y"), Map.of()), "dl_main");
    } catch (RuntimeException e) {
      log.warn("강의의견 상태를 읽지 못했습니다: {}", e.getClass().getSimpleName());
      return List.of();
    }
  }

  private List<EvaluationCourse> toCourses(List<JsonNode> surveys, List<JsonNode> grades) {
    Map<String, EvaluationCourse> courses = new LinkedHashMap<>();
    for (JsonNode row : grades) {
      OpinionState opinion = switch (text(row, "CQIBOARD")) {
        case "완료" -> OpinionState.DONE;
        case "미완료" -> OpinionState.LEFT;
        default -> OpinionState.UNKNOWN;
      };
      courses.put(key(row), new EvaluationCourse(text(row, "CURI_NO"), text(row, "CLASS"), text(row, "CURI_NM"), surveysOf(surveys, row), opinion));
    }
    for (JsonNode row : surveys) {
      courses.computeIfAbsent(key(row), key -> new EvaluationCourse(
          text(row, "CURI_NO"), text(row, "CLASS"), text(row, "CURI_INFO_NM"), surveysOf(surveys, row), OpinionState.UNKNOWN));
    }
    return List.copyOf(courses.values());
  }

  private List<Survey> surveysOf(List<JsonNode> surveys, JsonNode course) {
    return surveys.stream().filter(row -> key(row).equals(key(course)))
        .map(row -> new Survey(text(row, "EMP_NM"), "실시".equals(text(row, "RESPONSE_YN")))).toList();
  }

  private JsonNode findSurvey(Opened opened, String courseNumber, String section, String instructor) {
    return opened.surveys().stream().filter(row -> isCourse(row, courseNumber, section) && text(row, "EMP_NM").equals(instructor))
        .findFirst().orElseThrow();
  }

  private JsonNode readSheet(SisSession session, Opened opened, JsonNode survey) {
    return session.request(PATH + "doList.do", opened.screen().params(), Map.of("dm_searchSub", toSheetSearch(session, opened, survey)));
  }

  private List<JsonNode> readChoices(SisSession session, Opened opened) {
    return rows(session.request(PATH + "doOnload.do", opened.screen().params(), Map.of()), "dl_code_quesNoRes");
  }

  private Map<String, String> toSheetSearch(SisSession session, Opened opened, JsonNode survey) {
    Map<String, String> search = new HashMap<>(opened.search());
    search.put("STUDENT_NO", session.studentId());
    COURSE_FIELDS.forEach(field -> search.put(field, text(survey, field)));
    return search;
  }

  private boolean isCourse(JsonNode row, String courseNumber, String section) {
    return text(row, "CURI_NO").equals(courseNumber) && text(row, "CLASS").equals(section);
  }

  private String key(JsonNode row) {
    return text(row, "CURI_NO") + "-" + text(row, "CLASS");
  }

  private List<JsonNode> rows(JsonNode response, String list) {
    if (!response.path(list).isArray()) {
      throw new IllegalStateException("학사정보시스템 응답에 목록이 없습니다");
    }
    return response.path(list).valueStream().toList();
  }

  private LocalDate first(List<LocalDate> dates) {
    return dates.isEmpty() ? null : dates.getFirst();
  }

  private LocalDate last(List<LocalDate> dates) {
    return dates.isEmpty() ? null : dates.getLast();
  }

  private String text(JsonNode row, String field) {
    return row.path(field).asString("").strip();
  }
}
