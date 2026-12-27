package com.twinfang.sejongcampus.classics.infrastructure.client;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.classics.core.ClassicBook;
import com.twinfang.sejongcampus.classics.core.ClassicBook.State;
import com.twinfang.sejongcampus.classics.core.ClassicExam;
import com.twinfang.sejongcampus.classics.core.ClassicProgress;
import com.twinfang.sejongcampus.classics.core.ClassicProgress.Area;
import com.twinfang.sejongcampus.classics.core.ClassicReservation;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.DayOfWeek;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.web.util.HtmlUtils;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

// 대양휴머니티칼리지의 고전독서인증 화면. 책 목록과 취소만 JSON이고 나머지는 HTML을 읽는다
// 화면에 학번과 이름이 들어 있어 응답과 예외 메시지를 로그에 남기지 않는다
@Slf4j
@Component
@RequiredArgsConstructor
public class ClassicClient {

  private static final String HOST = "classic.sejong.ac.kr";
  private static final String BASE_URL = "https://" + HOST + "/classic/reading/";
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(15);
  // 방금 이은 접속으로도 본인 확인이 안 되면 비밀번호를 다시 받아도 소용없다
  private static final Duration JUST_CONNECTED = Duration.ofMinutes(1);
  private static final int CONCURRENT_REQUESTS = 5;
  private static final int MAX_ATTEMPTS = 2;
  private static final int MAX_MESSAGE = 200;
  private static final List<String> AREA_CODES = List.of("1000", "2000", "3000", "4000");
  private static final String AVAILABLE = "NP";
  private static final String PASSED = "P";

  private static final Pattern BODY = Pattern.compile("<tbody>(.*?)</tbody>", Pattern.DOTALL);
  private static final Pattern ROW = Pattern.compile("<tr[^>]*>(.*?)</tr>", Pattern.DOTALL);
  private static final Pattern CELL = Pattern.compile("<t[hd][^>]*>(.*?)</t[hd]>", Pattern.DOTALL);
  private static final Pattern PLACE = Pattern.compile("class=\"b-title\">([^<]*)<");
  private static final Pattern EXAM_ID = Pattern.compile("addApply\\('([^']+)'\\)");
  private static final Pattern RESERVATION_ID = Pattern.compile("cancelApp\\('([^']+)'\\)");
  private static final Pattern TERM_ID = Pattern.compile("id=\"opTermId\"[^>]*value=\"([^\"]+)\"");
  private static final Pattern AREA_NAME = Pattern.compile("(.+?)\\s*\\((\\d+)권\\)");
  private static final Pattern TIME_RANGE = Pattern.compile("(\\d{2}:\\d{2})\\s*~\\s*(\\d{2}:\\d{2})");
  private static final Pattern NUMBER = Pattern.compile("\\d+");
  private static final Pattern ALERT = Pattern.compile("alert\\(\\s*[\"']([^\"']+)[\"']");

  private final SchoolGate schoolGate;
  private final ClassicBookCatalog catalog;
  private final JsonMapper jsonMapper;

  public ClassicProgress getProgress(SisSession session, LocalDate today) {
    List<Area> areas = new ArrayList<>();
    for (List<String> cells : cells(get(session, "status.do"), "영역별 인증현황")) {
      Matcher name = AREA_NAME.matcher(cells.getFirst());
      if (name.matches()) {
        // 책 목록은 "동서양의 문학"이라고 적는다
        areas.add(new Area(name.group(1).replace("·", ""), Integer.parseInt(name.group(2)), number(cells.getLast())));
      }
    }
    if (areas.isEmpty()) {
      throw unreadable("인증 현황");
    }
    return new ClassicProgress(areas, getReservations(session, today));
  }

  public List<ClassicReservation> getReservations(SisSession session, LocalDate today) {
    return rows(get(session, "register-status.do"), "시험 응시 예정 목록").stream()
        .map(row -> toReservation(row, today)).toList();
  }

  // 시험은 평일에만 있다
  public List<ClassicExam> findExams(SisSession session, LocalDate from, LocalDate to) {
    List<LocalDate> dates = from.datesUntil(to.plusDays(1))
        .filter(date -> date.getDayOfWeek() != DayOfWeek.SATURDAY && date.getDayOfWeek() != DayOfWeek.SUNDAY).toList();
    try (ExecutorService executor = Executors.newFixedThreadPool(CONCURRENT_REQUESTS)) {
      List<Future<List<ClassicExam>>> pages = dates.stream().map(date -> executor.submit(() -> findExams(session, date))).toList();
      List<ClassicExam> exams = new ArrayList<>();
      for (Future<List<ClassicExam>> page : pages) {
        exams.addAll(page.get());
      }
      return exams;
    } catch (ExecutionException e) {
      throw e.getCause() instanceof CustomException known ? known : unreadable("시험 목록");
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new CustomException(ErrorCode.CLASSICS_UNAVAILABLE);
    }
  }

  // 학교는 시험으로 합격한 책만 막는다. 수업이나 대회로 인증한 책과 두 번 떨어진 책은 인증 현황과 견줘 거른다
  public List<ClassicBook> getBooks(SisSession session, String examId) {
    String status = get(session, "status.do");
    List<String> certified = Stream.of(
            cells(status, "과목 대체 인증 현황").stream().filter(it -> "이수".equals(it.getLast())).map(it -> it.get(3)),
            cells(status, "교과연계 인증 현황").stream().filter(it -> "이수".equals(it.getLast())).map(it -> it.get(3)),
            cells(status, "대회 인증 현황").stream().map(it -> it.get(3)))
        .flatMap(it -> it).toList();
    // 년도/학기, 영역명, 도서명, 응시일자, 점수, 합격여부
    List<List<String>> failed = cells(status, "인증 시험 현황").stream().filter(it -> !"합격".equals(it.getLast()))
        .sorted(Comparator.comparing((List<String> it) -> it.get(3)).reversed()).toList();
    String termId = getTermId(session, examId);
    return AREA_CODES.stream().flatMap(area -> readBooks(session, termId, area).valueStream())
        .map(book -> toBook(book, certified, failed)).toList();
  }

  // 보내기 전에 자리와 책을 다시 확인하고, 예약은 한 번만 보낸다
  public ClassicReservation reserve(SisSession session, String bookCode, String examId, LocalDate date, LocalDate today) {
    ClassicExam exam = findExams(session, date).stream().filter(it -> examId.equals(it.id())).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.EXAM_FULL));
    if (!exam.hasSeat()) {
      throw new CustomException(ErrorCode.EXAM_FULL);
    }
    ClassicBook book = getBooks(session, examId).stream().filter(it -> it.code().equals(bookCode)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.INVALID_EXAM_REQUEST));
    if (book.state() != State.NEW && book.state() != State.RETRY) {
      throw new CustomException(ErrorCode.INVALID_EXAM_REQUEST, "지금은 이 책으로 시험을 볼 수 없어요. 다른 책을 골라 주세요.");
    }
    String areaCode = bookCode.charAt(0) + "000";
    String termId = getTermId(session, examId);
    try {
      HttpResponse<String> sent = post(session, "register/addAppInfo.do",
          Map.of("shInfoId", examId, "opTermId", termId, "bkAreaCode", areaCode, "bkCode", bookCode));
      // 학교는 됐는지 알려 주지 않고 내 예약으로 넘긴다. 내 예약에 있어야 된 것이다
      return getReservations(session, today).stream()
          .filter(it -> it.date().equals(date) && it.start().equals(exam.start()) && it.title().equals(book.title())).findFirst()
          .orElseThrow(() -> rejected(sent.body()));
    } catch (CustomException e) {
      throw e.getErrorCode() == ErrorCode.EXAM_REJECTED ? e : new CustomException(ErrorCode.RESERVATION_UNCONFIRMED);
    }
  }

  public void cancel(SisSession session, String reservationId) {
    JsonNode result;
    try {
      // 주소의 철자는 학교가 쓰는 그대로다
      result = jsonMapper.readTree(post(session, "register/cencelSchedule.do", Map.of("opAppInfoId", reservationId)).body());
    } catch (CustomException | JacksonException e) {
      throw new CustomException(ErrorCode.CANCEL_UNCONFIRMED);
    }
    if (!"success".equals(result.path("status").asString(""))) {
      log.warn("학교가 고전독서 시험 취소를 받아 주지 않았습니다");
      throw rejected(result.path("msg").asString(""), "학교가 취소를 받아 주지 않았어요. 내 예약을 다시 확인해 주세요.");
    }
  }

  private List<ClassicExam> findExams(SisSession session, LocalDate date) {
    return rows(get(session, "register.do?shDate=" + date), "독서당 예약신청 목록").stream().map(row -> {
      List<String> cells = cells(row);
      Matcher id = EXAM_ID.matcher(row), place = PLACE.matcher(row);
      if (cells.size() < 7 || !place.find()) {
        throw unreadable("시험 목록");
      }
      return new ClassicExam(id.find() ? id.group(1) : null, date, cells.get(3), text(place.group(1)), number(cells.get(5)), number(cells.get(6)));
    }).toList();
  }

  private ClassicReservation toReservation(String row, LocalDate today) {
    List<String> cells = cells(row);
    Matcher time = TIME_RANGE.matcher(row), place = PLACE.matcher(row), id = RESERVATION_ID.matcher(row);
    if (cells.size() < 5 || !time.find() || !place.find()) {
      throw unreadable("내 예약");
    }
    LocalDate date = LocalDate.parse(cells.get(1));
    String reservationId = id.find() ? id.group(1) : null;
    // 당일에는 취소할 수 없다
    return new ClassicReservation(reservationId, catalog.titleOf(cells.get(4)), date, time.group(1), time.group(2),
        text(place.group(1)), reservationId != null && date.isAfter(today));
  }

  private ClassicBook toBook(JsonNode book, List<String> certified, List<List<String>> failed) {
    String name = book.path("bkName").asString("").strip();
    String status = book.path("bkStatus").asString("");
    ClassicBookCatalog.Entry entry = catalog.find(book.path("bkCode").asString(), name);
    List<List<String>> attempts = failed.stream().filter(it -> ClassicBookCatalog.isSame(it.get(2), name)).toList();
    State state = PASSED.equals(status) || certified.stream().anyMatch(it -> ClassicBookCatalog.isSame(it, name)) ? State.CERTIFIED
        : book.path("appCount").asInt(0) > 0 ? State.RESERVED
        : !AVAILABLE.equals(status) || attempts.size() >= MAX_ATTEMPTS ? State.USED_UP
        : attempts.isEmpty() ? State.NEW : State.RETRY;
    Integer lastScore = attempts.stream().map(it -> it.get(4)).filter(it -> it.matches("\\d+")).map(Integer::valueOf).findFirst().orElse(null);
    return new ClassicBook(entry.code(), entry.title(), entry.author(), book.path("bkAreaName").asString("").strip(), state, lastScore);
  }

  private JsonNode readBooks(SisSession session, String termId, String areaCode) {
    try {
      JsonNode books = jsonMapper.readTree(post(session, "register/getBookList.do", Map.of("opTermId", termId, "bkAreaCode", areaCode)).body())
          .path("result");
      if (books.isArray()) {
        return books;
      }
    } catch (JacksonException e) {
      // 아래에서 읽지 못한 것으로 답한다
    }
    throw unreadable("책 목록");
  }

  private String getTermId(SisSession session, String examId) {
    Matcher termId = TERM_ID.matcher(get(session, "register-info.do?shInfoId=" + encode(examId)));
    if (!termId.find()) {
      throw unreadable("신청서");
    }
    return termId.group(1);
  }

  // 표가 비었으면 "검색된 결과가 없습니다." 한 칸만 있다
  private List<String> rows(String page, String summary) {
    int table = page.indexOf("summary=\"" + summary + "\"");
    Matcher body = BODY.matcher(page);
    if (table < 0 || !body.find(table)) {
      throw unreadable(summary);
    }
    return ROW.matcher(body.group(1)).results().map(it -> it.group(1)).filter(row -> cells(row).size() > 1).toList();
  }

  private List<List<String>> cells(String page, String summary) {
    return rows(page, summary).stream().map(ClassicClient::cells).toList();
  }

  private static List<String> cells(String row) {
    return CELL.matcher(row).results().map(it -> text(it.group(1))).toList();
  }

  private static String text(String html) {
    return HtmlUtils.htmlUnescape(html.replaceAll("<[^>]+>", " ")).replaceAll("[\\s\\u00a0]+", " ").strip();
  }

  private static int number(String text) {
    Matcher number = NUMBER.matcher(text);
    if (!number.find()) {
      throw unreadable("숫자");
    }
    return Integer.parseInt(number.group());
  }

  private static CustomException unreadable(String part) {
    log.error("고전독서인증 화면을 읽지 못했습니다: {}", part);
    return new CustomException(ErrorCode.CLASSICS_UNAVAILABLE);
  }

  // 내 예약 화면에도 다른 까닭의 alert가 있어 그 화면이 아닐 때만 학교의 답으로 읽는다
  private static CustomException rejected(String page) {
    log.warn("고전독서 시험을 신청했지만 내 예약에 없습니다");
    Matcher alert = ALERT.matcher(page);
    return rejected(!page.contains("시험 응시 예정 목록") && alert.find() ? alert.group(1) : "", ErrorCode.EXAM_REJECTED.getMessage());
  }

  private static CustomException rejected(String schoolMessage, String fallback) {
    String reason = text(schoolMessage);
    return new CustomException(ErrorCode.EXAM_REJECTED,
        reason.isEmpty() ? fallback : "학교에서 이렇게 답했어요: " + reason.substring(0, Math.min(reason.length(), MAX_MESSAGE)));
  }

  private String get(SisSession session, String path) {
    HttpResponse<String> response = exchange(session, request(path).GET());
    if (response.statusCode() != 200) {
      log.warn("고전독서인증 화면이 {}로 답했습니다", response.statusCode());
      throw new CustomException(ErrorCode.CLASSICS_UNAVAILABLE);
    }
    return response.body();
  }

  private HttpResponse<String> post(SisSession session, String path, Map<String, String> form) {
    HttpResponse<String> response = exchange(session, request(path)
        .header("Content-Type", "application/x-www-form-urlencoded; charset=UTF-8")
        .POST(BodyPublishers.ofString(form.entrySet().stream()
            .map(entry -> entry.getKey() + "=" + encode(entry.getValue())).collect(Collectors.joining("&")))));
    if (response.statusCode() >= 400) {
      log.warn("고전독서인증 요청에 {}로 답했습니다", response.statusCode());
      throw new CustomException(ErrorCode.CLASSICS_UNAVAILABLE);
    }
    return response;
  }

  private static HttpRequest.Builder request(String path) {
    return HttpRequest.newBuilder(URI.create(BASE_URL + path)).timeout(READ_TIMEOUT).header("User-Agent", "sejong-campus");
  }

  // 로그인이 풀리면 포털의 로그인 화면으로 넘긴다
  private HttpResponse<String> exchange(SisSession session, HttpRequest.Builder request) {
    HttpResponse<String> response;
    try {
      response = schoolGate.send(session.portalClient(), request.build());
    } catch (IOException e) {
      log.warn("고전독서인증센터에 연결하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.CLASSICS_UNAVAILABLE);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new CustomException(ErrorCode.CLASSICS_UNAVAILABLE);
    }
    if (!HOST.equals(response.uri().getHost()) || response.headers().firstValue("Location").filter(it -> it.contains("/login")).isPresent()) {
      boolean justConnected = session.connectedAt().plus(JUST_CONNECTED).isAfter(Instant.now());
      log.warn("포털 접속으로 고전독서인증센터에 들어가지 못했습니다");
      throw new CustomException(justConnected ? ErrorCode.CLASSICS_UNAVAILABLE : ErrorCode.SCHOOL_LOGIN_REQUIRED);
    }
    return response;
  }

  private static String encode(String value) {
    return URLEncoder.encode(value, StandardCharsets.UTF_8);
  }
}
