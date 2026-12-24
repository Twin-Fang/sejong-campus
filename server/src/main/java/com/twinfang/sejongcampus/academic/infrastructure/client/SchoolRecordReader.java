package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.CurrentGrades;
import com.twinfang.sejongcampus.academic.core.CurrentGrades.Course;
import com.twinfang.sejongcampus.academic.core.CurrentGrades.Item;
import com.twinfang.sejongcampus.academic.core.CurrentGrades.State;
import com.twinfang.sejongcampus.academic.core.SchoolFinance;
import com.twinfang.sejongcampus.academic.core.SchoolFinance.Payment;
import com.twinfang.sejongcampus.academic.core.SchoolFinance.Scholarship;
import com.twinfang.sejongcampus.academic.core.SchoolFinance.Semester;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession.Screen;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.StreamSupport;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

// 학사정보시스템의 장학이력조회, 등록이력조회, 당학기성적조회 화면을 읽는다
// 응답에 생년월일, 휴대폰, 계좌가 섞여 있어 쓰는 항목만 옮긴다
@Component
public class SchoolRecordReader {

  private static final Pattern NUMBER = Pattern.compile("-?\\d+(\\.\\d+)?");
  private static final Pattern GRADE = Pattern.compile("[A-F][+0]?|FA|P|NP");
  private static final Pattern DATE = Pattern.compile("\\d{4}-\\d{2}-\\d{2}");
  // 의견미등록처럼 강의평가나 강의의견을 내야 볼 수 있는 과목의 표시
  private static final Pattern EVALUATION = Pattern.compile("평가|의견");
  // REC_ITEM_n_NM의 순서대로 점수가 들어 있는 항목
  private static final List<String> SCORE_FIELDS = List.of(
      "EXAM1_SCO", "EXAM2_SCO", "REPORT_SCO", "ATTEND_SCO", "REC_ITEM_5_SCO", "REC_ITEM_6_SCO");

  public SchoolFinance readFinance(SisSession session) {
    Map<Term, List<Scholarship>> scholarships = rows(
        session.search(session.open("sub", "SubSchoMasterOneQ"), "doList", Map.of(), Map.of()), "dl_mainList").stream()
        .collect(Collectors.groupingBy(this::toTerm, Collectors.mapping(this::toScholarship, Collectors.toList())));
    // 화면을 여는 이름과 조회하는 이름이 다르다
    Screen opened = session.open("suc", "SucRgstMasterSelfGuideQ");
    Map<Term, Payment> payments = new HashMap<>();
    rows(session.search(new Screen("suc", "SucRgstMasterSelfQ", opened.params()), "doList", Map.of(), Map.of()), "dl_main")
        .forEach(row -> payments.merge(toTerm(row), toPayment(row), this::sum));
    TreeSet<Term> terms = new TreeSet<>(Comparator.reverseOrder());
    terms.addAll(scholarships.keySet());
    terms.addAll(payments.keySet());
    return new SchoolFinance(
        scholarships.values().stream().flatMap(List::stream).mapToLong(Scholarship::amount).sum(),
        terms.stream().map(term -> new Semester(term, payments.get(term), scholarships.getOrDefault(term, List.of()))).toList());
  }

  // 학교 화면처럼 조회 기간을 먼저 확인하고, 기간일 때만 성적을 조회한다
  public CurrentGrades readCurrentGrades(SisSession session) {
    Screen screen = session.open("sug", "SugRecordNowQ");
    String scheduleGroup = text(session.getStudent(screen), "CORS_SCHE_GRP_CD");
    JsonNode period = session.search(screen, "doSelfserv", Map.of(
        "YEAR", "", "SMT_CD", "", "STUDENT_NM", "", "CORS_SCHE_GRP_CD", scheduleGroup, "KEY_RECORD_YN", ""), Map.of())
        .path("dl_selfServ").path(0);
    if (period.isMissingNode()) {
      return new CurrentGrades(false, null, null, null, List.of());
    }
    Term term = toTerm(period);
    List<LocalDate> dates = DATE.matcher(text(period, "SELF_SERV_TIME")).results()
        .map(match -> LocalDate.parse(match.group())).toList();
    LocalDate from = dates.isEmpty() ? null : dates.getFirst();
    LocalDate to = dates.isEmpty() ? null : dates.getLast();
    if (!"Y".equals(text(period, "VALID_YN"))) {
      return new CurrentGrades(false, term, from, to, List.of());
    }
    JsonNode grades = session.search(screen, "doList", Map.of(
        "YEAR", String.valueOf(term.year()), "SMT_CD", term.code(), "STUDENT_NM", "",
        "CORS_SCHE_GRP_CD", scheduleGroup, "KEY_RECORD_YN", "Y"), Map.of());
    return new CurrentGrades(true, term, from, to, rows(grades, "dl_main").stream().map(this::toCourse).toList());
  }

  // 공개되지 않은 과목도 총점 칸에는 숫자가 온다. 학교 화면이 가린 값이라 옮기지 않는다
  private Course toCourse(JsonNode row) {
    String grade = text(row, "GRADE");
    State state = GRADE.matcher(grade).matches() ? State.POSTED
        : EVALUATION.matcher(grade).find() ? State.EVALUATION_REQUIRED : State.NOT_POSTED;
    boolean posted = state == State.POSTED;
    return new Course(text(row, "CURI_NO"), text(row, "CURI_NM"), text(row, "CURI_TYPE_CD_NM"), number(row, "CDT"), state,
        posted ? grade : null, posted ? number(row, "SCO") : null, posted ? toItems(row) : List.of());
  }

  // 이름은 "중간고사\n(30%)"처럼 비율과 함께 온다. 총점에 들어가지 않는 항목은 뺀다
  private List<Item> toItems(JsonNode row) {
    return IntStream.rangeClosed(1, SCORE_FIELDS.size())
        .mapToObj(n -> new Item(text(row, "REC_ITEM_" + n + "_NM").replaceAll("\\s*\\(.*", ""),
            number(row, "REC_ITEM_" + n + "_PCT"), number(row, SCORE_FIELDS.get(n - 1))))
        .filter(item -> item.weight() != null && item.weight().signum() > 0).toList();
  }

  private Scholarship toScholarship(JsonNode row) {
    String paidOn = text(row, "SCHO_PAY_DT");
    return new Scholarship(text(row, "SCHO_NM"), text(row, "INOUT_DIV_CD_NM"), text(row, "PAY_DIV_CD_NM"), amount(row, "TOT_SCHO_AMT"),
        paidOn.matches("\\d{8}") ? LocalDate.parse(paidOn, DateTimeFormatter.BASIC_ISO_DATE) : null);
  }

  private Payment toPayment(JsonNode row) {
    return new Payment(amount(row, "TOT_RGST_AMT"), amount(row, "TOT_SCHO_AMT"), amount(row, "TOT_DEMAND_AMT"), amount(row, "TOT_PAY_AMT"));
  }

  private Payment sum(Payment a, Payment b) {
    return new Payment(a.tuition() + b.tuition(), a.deducted() + b.deducted(), a.billed() + b.billed(), a.paid() + b.paid());
  }

  // 학기 이름이 따로 없는 화면은 "2026/2학기"에서 읽는다
  private Term toTerm(JsonNode row) {
    String name = text(row, "SMT_CD_NM");
    return new Term(Integer.parseInt(text(row, "YEAR")), text(row, "SMT_CD"),
        name.isEmpty() ? text(row, "YEAR_SMT_INFO").replaceFirst("^\\d+/", "") : name);
  }

  private List<JsonNode> rows(JsonNode response, String list) {
    JsonNode rows = response.path(list);
    if (!rows.isArray()) {
      throw new IllegalStateException("학사정보시스템 응답에 목록이 없습니다");
    }
    return StreamSupport.stream(rows.spliterator(), false).toList();
  }

  private String text(JsonNode row, String field) {
    return row.path(field).asString("").strip();
  }

  private BigDecimal number(JsonNode row, String field) {
    String value = text(row, field);
    return NUMBER.matcher(value).matches() ? new BigDecimal(value) : null;
  }

  private long amount(JsonNode row, String field) {
    BigDecimal value = number(row, field);
    return value == null ? 0 : value.longValue();
  }
}
