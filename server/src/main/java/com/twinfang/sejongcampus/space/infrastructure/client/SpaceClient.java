package com.twinfang.sejongcampus.space.infrastructure.client;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.space.core.Companion;
import com.twinfang.sejongcampus.space.core.MySeat;
import com.twinfang.sejongcampus.space.core.MySpaces;
import com.twinfang.sejongcampus.space.core.ReadingRoom;
import com.twinfang.sejongcampus.space.core.ReadingRoomMap;
import com.twinfang.sejongcampus.space.core.SpaceKind;
import com.twinfang.sejongcampus.space.core.SpaceKind.Group;
import com.twinfang.sejongcampus.space.core.SpaceReservation;
import com.twinfang.sejongcampus.space.core.SpaceReservation.Status;
import com.twinfang.sejongcampus.space.core.SpaceSlot;
import com.twinfang.sejongcampus.space.infrastructure.properties.LibraryProperties;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.MatchResult;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

// 학술정보원 예약 화면(libseat). JSON이 없어 HTML을 읽는다
// 주소에 token이, 본문에 다른 학생의 학번과 이름이 들어 있다. 로그에는 주소, 응답, 예외 메시지를 남기지 않고 화면의 뼈대만 남긴다
@Slf4j
@Component
@RequiredArgsConstructor
public class SpaceClient {

  // 신청할 수 있는 한 칸. href는 학교의 신청 화면 주소이고 roomNo는 신청에 쓰는 방 번호다
  public record Cell(String href, String roomNo) {
  }

  // 포털 접속이 끊겨 학술정보원이 본인을 확인하지 못했다
  public static class NotSignedInException extends RuntimeException {
  }

  // 학교가 답은 했지만 이 화면만 읽지 못했다
  private static class PageException extends CustomException {
    PageException() {
      super(ErrorCode.SPACE_UNAVAILABLE);
    }
  }

  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(15);
  private static final DateTimeFormatter DATE = DateTimeFormatter.BASIC_ISO_DATE;
  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HHmm");
  // 학교는 화면의 크기가 7100~7400바이트쯤이면 502로 답한다(2026-12-24 확인, 실패 구간은 넓어야 1000바이트).
  // 제목은 화면에 8번 넘게 되풀이되므로 길게 바꾸면 그 구간을 벗어난다
  private static final String TITLE_PARAMETER = "sroomTitle=x&";
  private static final String LONG_TITLE_PARAMETER = "sroomTitle=" + "x".repeat(150) + "&";
  private static final int MAX_MESSAGE = 200;
  private static final int MAX_OUTLINE = 3000;

  private static final Pattern TOKEN = Pattern.compile("[?&]token=([A-Za-z0-9%._~+/=-]+)[\"'&]");
  private static final Pattern TITLE = Pattern.compile("class=[\"']at-title[\"']>\\s*<span>([^<]*)</span>");
  private static final Pattern ROW_TIME = Pattern.compile("class=[\"']avl-time[\"']>\\s*(\\d{1,2}):(\\d{2})");
  private static final Pattern BUTTON = Pattern.compile("class=[\"']avl-button[\"']>(.*?)</div>", Pattern.DOTALL);
  private static final Pattern HREF = Pattern.compile("href=[\"']([^\"']+)[\"']");
  private static final Pattern MIN_PEOPLE = Pattern.compile("최소\\s*인원\\s*:?\\s*(\\d{1,2})\\s*인");
  private static final Pattern RESULT_CODE = Pattern.compile("<resultCode>\\s*(?:<!\\[CDATA\\[)?\\s*(-?\\w+)");
  private static final Pattern RESULT_MESSAGE = Pattern.compile("<resultMsg>\\s*(?:<!\\[CDATA\\[)?(.*?)(?:\\]\\]>)?\\s*</resultMsg>", Pattern.DOTALL);

  private static final Pattern ITEM = Pattern.compile("<\\w+[^>]*class=[\"'](?:[^\"']*\\s)?item(?:\\s[^\"']*)?[\"'][^>]*>");
  private static final Pattern ITEM_DATE = Pattern.compile("(\\d{4})\\.(\\d{1,2})\\.(\\d{1,2})");
  private static final Pattern ITEM_TIME = Pattern.compile("(\\d{1,2}):(\\d{2})\\s*~\\s*(\\d{1,2}):(\\d{2})");
  // 학교는 "02스터디룸"이라고 적는다. 앞의 시간(15:00)을 방 번호로 읽지 않는다
  private static final Pattern STUDY_ROOM = Pattern.compile("(?<![:\\d])(\\d{2})스터디룸|스터디룸\\s*(\\d{1,2})(?![\\d:인])");
  private static final Pattern LOUNGE_ROOM = Pattern.compile("SL\\s*0?(\\d{1,2})(?!\\d)");
  private static final Pattern CANCEL_CALL = Pattern.compile("cancelSroom\\s*\\(([^)]*)\\)");
  private static final Pattern CANCEL_FUNCTION = Pattern.compile("function\\s+cancelSroom\\s*\\(([^)]*)\\)");
  private static final Pattern READING_ROOM = Pattern.compile(
      "seatMap\\.php\\?param_room_no=(\\d+)[^>]*>\\s*(?:<(?!h5)[^>]*>\\s*)*<h5>\\s*(.+?)\\s+(\\d+)\\s*/\\s*(\\d+)\\s*</h5>");
  private static final Pattern SEAT = Pattern.compile("setSeat\\('\\d+','(\\d+)'\\)");
  // _over는 사용 중, _reserved는 고정석이다
  private static final Pattern TAKEN_SEAT = Pattern.compile("getElementById\\('(\\d+)'\\)\\.setAttribute\\(\"class\",\\s*clsName\\+\"_\\w+\"");
  private static final Pattern MY_SEAT = Pattern.compile("열람실\\s*([^\\s].*?)?\\s*좌석번호\\s*(\\d*)\\s*사용시간\\s*(.*?)\\s*연장\\s*횟\\s*수\\s*(\\d*)");
  private static final Pattern PENALTY = Pattern.compile("제재기간\\s*(.*?)\\s*메인화면");
  private static final Pattern BLOCK_COMMENT = Pattern.compile("/\\*.*?\\*/", Pattern.DOTALL);
  private static final Pattern COMMENT = Pattern.compile("<!--.*?-->", Pattern.DOTALL);
  private static final Pattern SCRIPT = Pattern.compile("<script.*?</script>", Pattern.DOTALL | Pattern.CASE_INSENSITIVE);
  private static final Pattern TAG = Pattern.compile("<(\\w+)([^>]*)>");
  private static final Pattern CLASS = Pattern.compile("class=[\"']([^\"']*)[\"']");
  private static final Pattern FUNCTION = Pattern.compile("(?:on\\w+\\s*=\\s*[\"']|javascript:)[^\"']*?([A-Za-z_]\\w*)\\s*\\(");

  private final SchoolGate schoolGate;
  private final LibraryProperties libraryProperties;
  private final ReadingRoomLayouts readingRoomLayouts;
  // 빈 시간은 로그인하지 않고 읽는다
  private final HttpClient guest = HttpClient.newBuilder()
      .version(HttpClient.Version.HTTP_1_1).connectTimeout(CONNECT_TIMEOUT).build();

  // 방마다 신청할 수 있는 칸. 여는 시간과 지난 시간은 거르지 않는다
  // 학교가 12인실 화면만 502로 답한 적이 있어(2026-12-24) 읽지 못한 묶음은 빼고 준다. 하나도 못 읽거나 연결이 안 되면 멈춘다
  public Map<String, Map<LocalTime, Cell>> findCells(SpaceKind kind, LocalDate date) {
    Map<String, Map<LocalTime, Cell>> cells = new HashMap<>();
    PageException failure = null;
    for (Group group : kind.getGroups()) {
      try {
        cells.putAll(findCells(guest, "", kind, group, date));
      } catch (PageException e) {
        failure = e;
      }
    }
    if (cells.isEmpty() && failure != null) {
      throw failure;
    }
    return cells;
  }

  public List<ReadingRoom> getReadingRooms() {
    String page = COMMENT.matcher(get(guest, seatUrl("roomList.php"))).replaceAll("");
    List<ReadingRoom> rooms = READING_ROOM.matcher(page).results().map(room -> {
      int used = Integer.parseInt(room.group(3)), total = Integer.parseInt(room.group(4));
      return new ReadingRoom(Integer.parseInt(room.group(1)), room.group(2), total, Math.max(0, total - used));
    }).toList();
    if (rooms.isEmpty()) {
      throw unreadable("열람실 목록", page);
    }
    return rooms;
  }

  public ReadingRoomMap getReadingRoomMap(int id) {
    ReadingRoomLayouts.Layout layout = readingRoomLayouts.find(id)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "열람실을 찾지 못했어요. 목록에서 다시 골라 주세요."));
    String page = BLOCK_COMMENT.matcher(COMMENT.matcher(get(guest, seatUrl("seatMap.php?param_room_no=" + id + "&token="))).replaceAll("")).replaceAll("");
    // 학교가 자리를 바꾸면 잰 위치가 맞지 않아 보여 주지 않는다
    if (!numbers(SEAT, page).equals(layout.seats().stream().map(List::getFirst).collect(Collectors.toSet()))) {
      throw unreadable("좌석 배치도", page);
    }
    // 제1열람실A와 B는 서로의 좌석까지 표시해 온다. 이 방에 있는 좌석만 본다
    Set<Integer> taken = numbers(TAKEN_SEAT, page);
    return new ReadingRoomMap(id, layout.name(), layout.width(), layout.height(), layout.seats().stream()
        .map(seat -> new ReadingRoomMap.Seat(seat.get(0), seat.get(1), seat.get(2), !taken.contains(seat.get(0)))).toList());
  }

  public MySeat getMySeat(SisSession session) {
    String page = COMMENT.matcher(get(session.portalClient(), seatUrl("mySeat.php?token=" + enter(session, SpaceKind.STUDY)))).replaceAll("");
    String text = toText(SCRIPT.matcher(page.replaceAll("(?is)<style.*?</style>", "")).replaceAll(""));
    Matcher seat = MY_SEAT.matcher(text), penalty = PENALTY.matcher(text);
    if (!seat.find()) {
      throw unreadable("내 좌석", page);
    }
    String period = penalty.find() ? penalty.group(1) : "";
    return new MySeat(
        seat.group(1) == null || seat.group(2).isEmpty() ? null : new MySeat.Seat(seat.group(1), Integer.parseInt(seat.group(2)),
            seat.group(3), seat.group(4).isEmpty() ? 0 : Integer.parseInt(seat.group(4))),
        period.matches(".*\\d.*") ? period : null);
  }

  private static Set<Integer> numbers(Pattern pattern, String page) {
    return pattern.matcher(page).results().map(it -> Integer.parseInt(it.group(1))).collect(Collectors.toSet());
  }

  public MySpaces getReservations(SisSession session, String studentId) {
    String page = get(session.portalClient(), seatUrl("mySeat.php?token=" + enter(session, SpaceKind.STUDY)));
    return toMySpaces(page, studentId);
  }

  // 보내기 전에 빈 시간을 다시 확인하고, 신청은 한 번만 보낸다
  public SpaceReservation reserve(SisSession session, SpaceSlot slot, List<Companion> people) {
    HttpClient client = session.portalClient();
    String token = enter(session, slot.kind());
    Map<LocalTime, Cell> free = findCells(client, token, slot.kind(), slot.kind().groupOf(slot.room()), slot.date()).get(slot.room());
    if (!free.keySet().containsAll(slot.startTimes())) {
      throw new CustomException(ErrorCode.SPACE_TAKEN);
    }
    Cell cell = free.get(slot.start());
    // 주소에 "스터디룸"이 한글로 들어 있어 그대로는 요청과 헤더에 쓸 수 없다
    String formUrl = request(seatUrl(cell.href().replaceFirst("^\\./", "").replaceAll("\\s", "%20"))).build().uri().toASCIIString();
    String form = get(client, formUrl);
    Matcher minPeople = MIN_PEOPLE.matcher(form);
    if (minPeople.find() && people.size() < Integer.parseInt(minPeople.group(1))) {
      throw new CustomException(ErrorCode.INVALID_SPACE_REQUEST, "이 방은 나를 포함해 " + minPeople.group(1) + "명부터 쓸 수 있어요.");
    }
    // S-Lounge의 신청 화면은 방학이라 아직 보지 못했다. 스터디룸과 다른 주소로 보내는 화면이면 보내지 않는다
    if (slot.kind() == SpaceKind.LOUNGE && !form.contains("sroomReserve.php")) {
      log.error("S-Lounge 신청 화면이 스터디룸과 다릅니다: {}", outline(form));
      throw new CustomException(ErrorCode.SPACE_UNAVAILABLE);
    }
    Map<String, String> body = new LinkedHashMap<>();
    body.put("userID", people.stream().map(Companion::studentId).collect(Collectors.joining("|")));
    body.put("userName", people.stream().map(Companion::name).collect(Collectors.joining("|")));
    body.put("roomNo", cell.roomNo());
    body.put("reserveDate", DATE.format(slot.date()));
    body.put("startTime", TIME.format(slot.start()));
    body.put("useTime", String.valueOf(slot.hours() * 60));
    submit(client, "sroomReserve.php", formUrl, body, ErrorCode.RESERVATION_UNCONFIRMED);
    return new SpaceReservation(null, slot.kind(), slot.room(), slot.date(), slot.start(), slot.end(), Status.RESERVED, false);
  }

  public void cancel(SisSession session, String studentId, String reserveNo) {
    Map<String, String> body = new LinkedHashMap<>();
    body.put("userID", studentId);
    body.put("reserveNo", reserveNo);
    submit(session.portalClient(), "cancelSroom.php", seatUrl("mySeat.php"), body, ErrorCode.CANCEL_UNCONFIRMED);
  }

  // 포털에 로그인한 쿠키로 학술정보원에 들어가 예약 화면의 token을 받는다. 주소에 쓸 수 있게 이미 인코딩돼 있다
  private String enter(SisSession session, SpaceKind kind) {
    HttpClient client = session.portalClient();
    String entry = libraryProperties.siteUrl() + kind.getEntryPath();
    // 로그인을 마치면 다른 화면으로 넘기므로 응답은 보지 않고 다음 화면으로 확인한다
    exchange(client, request(libraryProperties.siteUrl() + "/login?retUrl=" + encode(entry)).GET());
    HttpResponse<String> response = exchange(client, request(entry).GET());
    Matcher token = TOKEN.matcher(response.body());
    if (!token.find()) {
      log.warn("학술정보원에서 token을 받지 못했습니다: {} {}", response.statusCode(), outline(response.body()));
      throw new NotSignedInException();
    }
    return token.group(1);
  }

  private Map<String, Map<LocalTime, Cell>> findCells(HttpClient client, String token, SpaceKind kind, Group group, LocalDate date) {
    String page = COMMENT.matcher(get(client, seatUrl("%s?token=%s&roomGB=%s&seatCnt=%d&seq=%d&%sreserveDate=%s&userId="
        .formatted(kind.getMapPage(), token, kind.getCode(), group.capacity(), group.seq(), TITLE_PARAMETER, DATE.format(date))))).replaceAll("");
    List<String> rooms = TITLE.matcher(page).results().map(title -> toRoom(kind, title.group(1))).toList();
    String[] rows = page.split("avl-data-slot");
    // 방의 순서나 화면이 바뀌면 다른 방을 예약할 수 있어 읽지 않고 멈춘다
    if (!rooms.equals(group.rooms()) || rows.length < 2) {
      throw unreadable("빈 시간", page);
    }
    Map<String, Map<LocalTime, Cell>> cells = new HashMap<>();
    rooms.forEach(room -> cells.put(room, new HashMap<>()));
    for (int i = 1; i < rows.length; i++) {
      Matcher time = ROW_TIME.matcher(rows[i]);
      List<String> buttons = BUTTON.matcher(rows[i]).results().map(button -> button.group(1)).toList();
      if (!time.find() || buttons.size() != rooms.size()) {
        throw unreadable("빈 시간", page);
      }
      LocalTime start = LocalTime.of(Integer.parseInt(time.group(1)), Integer.parseInt(time.group(2)));
      for (int j = 0; j < rooms.size(); j++) {
        Matcher href = HREF.matcher(buttons.get(j));
        if (href.find()) {
          // 길게 바꾼 제목이 신청 화면으로 따라가지 않게 되돌린다
          String link = href.group(1).replace("&amp;", "&").replace(LONG_TITLE_PARAMETER, TITLE_PARAMETER);
          if (!DATE.format(date).equals(parameter(link, "reserveDate")) || !TIME.format(start).equals(parameter(link, "startTime"))
              || !rooms.get(j).equals(toRoom(kind, parameter(link, "sroomName")))) {
            throw unreadable("빈 시간", page);
          }
          cells.get(rooms.get(j)).put(start, new Cell(link, parameter(link, "sroomNo")));
        }
      }
    }
    return cells;
  }

  private MySpaces toMySpaces(String html, String studentId) {
    String page = COMMENT.matcher(html).replaceAll("");
    if (!page.contains("스터디룸")) {
      throw unreadable("내 예약", page);
    }
    String body = SCRIPT.matcher(page).replaceAll("");
    List<Integer> starts = ITEM.matcher(body).results().map(MatchResult::start).toList();
    List<SpaceReservation> reservations = new ArrayList<>();
    boolean incomplete = false;
    for (int i = 0; i < starts.size(); i++) {
      String item = body.substring(starts.get(i), i + 1 < starts.size() ? starts.get(i + 1) : body.length());
      String text = toText(item);
      Matcher study = STUDY_ROOM.matcher(text), lounge = LOUNGE_ROOM.matcher(text);
      boolean isStudy = study.find(), isLounge = !isStudy && lounge.find();
      if (!isStudy && !isLounge && !text.contains("스터디룸") && !text.toLowerCase().contains("lounge")) {
        continue; // 열람실과 시네마룸
      }
      Matcher date = ITEM_DATE.matcher(text), time = ITEM_TIME.matcher(text);
      if ((!isStudy && !isLounge) || !date.find() || !time.find()) {
        log.error("내 예약의 한 줄을 읽지 못했습니다: {}", outline(item));
        incomplete = true;
        continue;
      }
      Status status = text.contains("사용완료") ? Status.USED : text.contains("예약취소") && !item.contains("cancelSroom") ? Status.CANCELED
          : text.contains("예약부도") ? Status.NO_SHOW : Status.RESERVED;
      String reserveNo = status == Status.RESERVED ? findReserveNo(item, page, studentId) : null;
      if (status == Status.RESERVED && reserveNo == null) {
        log.error("예약번호를 읽지 못했습니다: {}", outline(item));
      }
      String number = isLounge ? lounge.group(1) : study.group(1) != null ? study.group(1) : study.group(2);
      reservations.add(new SpaceReservation(reserveNo, isStudy ? SpaceKind.STUDY : SpaceKind.LOUNGE,
          isStudy ? "%02d".formatted(Integer.parseInt(number)) : "SL" + number,
          LocalDate.of(number(date, 1), number(date, 2), number(date, 3)),
          LocalTime.of(number(time, 1), number(time, 2)), LocalTime.of(number(time, 3), number(time, 4)), status, reserveNo != null));
    }
    if (starts.isEmpty()) {
      log.info("내 예약에 항목이 없습니다: {}", outline(page));
    }
    return new MySpaces(reservations, incomplete);
  }

  // 취소 버튼을 아직 본 적이 없다. 어느 값이 예약번호인지 확실할 때만 쓴다
  private static String findReserveNo(String item, String page, String studentId) {
    Matcher call = CANCEL_CALL.matcher(item);
    if (!call.find()) {
      return null;
    }
    List<String> values = arguments(call.group(1));
    Matcher function = CANCEL_FUNCTION.matcher(page);
    if (function.find()) {
      List<String> names = arguments(function.group(1));
      for (int i = 0; i < names.size() && i < values.size(); i++) {
        if (names.get(i).toLowerCase().contains("reserveno") && isReserveNo(values.get(i))) {
          return values.get(i);
        }
      }
    }
    List<String> candidates = values.stream().filter(value -> !value.equals(studentId) && isReserveNo(value)).toList();
    return candidates.size() == 1 ? candidates.getFirst() : null;
  }

  private static boolean isReserveNo(String value) {
    return value.matches("[A-Za-z0-9_-]*\\d[A-Za-z0-9_-]*");
  }

  private static List<String> arguments(String list) {
    return Pattern.compile(",").splitAsStream(list).map(value -> value.replaceAll("&quot;|&#0?39;|[\"'\\s]", "")).toList();
  }

  // 신청과 취소. 결과를 모르면 학교에는 됐을 수 있으므로 다시 보내지 않고 unconfirmed로 알린다
  private void submit(HttpClient client, String path, String referer, Map<String, String> form, ErrorCode unconfirmed) {
    String xml;
    try {
      HttpResponse<String> response = exchange(client, request(seatUrl(path))
          .header("Content-Type", "application/x-www-form-urlencoded; charset=UTF-8")
          .header("X-Requested-With", "XMLHttpRequest")
          .header("Referer", referer)
          .POST(BodyPublishers.ofString(form.entrySet().stream()
              .map(entry -> entry.getKey() + "=" + encode(entry.getValue())).collect(Collectors.joining("&")))));
      xml = response.statusCode() == 200 ? response.body() : "";
    } catch (CustomException e) {
      throw SchoolGate.isHeld(e) ? e : new CustomException(unconfirmed);
    }
    Matcher code = RESULT_CODE.matcher(xml);
    if (!code.find()) {
      log.error("학교의 답에서 결과를 읽지 못했습니다: {} {}", path, outline(xml));
      throw new CustomException(unconfirmed);
    }
    if (!"0".equals(code.group(1))) {
      Matcher message = RESULT_MESSAGE.matcher(xml);
      String reason = message.find() ? toText(message.group(1)) : "";
      log.warn("학교가 요청을 받아 주지 않았습니다: {} {}", path, code.group(1));
      throw new CustomException(ErrorCode.SPACE_REJECTED, reason.isEmpty() ? ErrorCode.SPACE_REJECTED.getMessage()
          : "학교에서 이렇게 답했어요: " + reason.substring(0, Math.min(reason.length(), MAX_MESSAGE)));
    }
  }

  private String get(HttpClient client, String url) {
    HttpResponse<String> response = exchange(client, request(url).GET());
    if (response.statusCode() == 502 && url.contains(TITLE_PARAMETER)) {
      response = exchange(client, request(url.replace(TITLE_PARAMETER, LONG_TITLE_PARAMETER)).GET());
    }
    if (response.statusCode() != 200) {
      log.warn("학술정보원 예약 화면이 {}로 답했습니다", response.statusCode());
      throw new PageException();
    }
    return response.body();
  }

  private HttpResponse<String> exchange(HttpClient client, HttpRequest.Builder request) {
    try {
      return schoolGate.send(client, request.build());
    } catch (IOException e) {
      log.warn("학술정보원에 연결하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.SPACE_UNAVAILABLE);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new CustomException(ErrorCode.SPACE_UNAVAILABLE);
    }
  }

  private HttpRequest.Builder request(String url) {
    try {
      return HttpRequest.newBuilder(URI.create(url)).timeout(READ_TIMEOUT).header("User-Agent", "sejong-campus");
    } catch (IllegalArgumentException e) {
      // 예외 메시지에 token이 든 주소가 있어 넘기지 않는다
      log.error("학술정보원의 주소를 읽지 못했습니다");
      throw new CustomException(ErrorCode.SPACE_UNAVAILABLE);
    }
  }

  private String seatUrl(String path) {
    return libraryProperties.seatUrl() + "/" + path;
  }

  private static CustomException unreadable(String screen, String html) {
    log.error("학술정보원의 {} 화면을 읽지 못했습니다: {}", screen, outline(html));
    return new PageException();
  }

  // "02스터디룸" → "02", "SL1" → "SL1"
  private static String toRoom(SpaceKind kind, String name) {
    Matcher number = Pattern.compile("\\d+").matcher(name);
    if (!number.find()) {
      return "";
    }
    return kind == SpaceKind.STUDY ? "%02d".formatted(Integer.parseInt(number.group())) : "SL" + Integer.parseInt(number.group());
  }

  private static String parameter(String link, String name) {
    Matcher matcher = Pattern.compile("[?&]" + name + "=([^&]*)").matcher(link);
    return matcher.find() ? matcher.group(1) : "";
  }

  private static int number(Matcher matcher, int group) {
    return Integer.parseInt(matcher.group(group));
  }

  private static String encode(String value) {
    return URLEncoder.encode(value, StandardCharsets.UTF_8);
  }

  private static String toText(String html) {
    return html.replaceAll("<[^>]*>", " ").replace("&nbsp;", " ").replaceAll("\\s+", " ").strip();
  }

  // 태그와 class, 부르는 함수의 이름만 남긴다. 글자와 주소, 함수에 넘기는 값은 뺀다
  private static String outline(String html) {
    String outline = TAG.matcher(html).results().map(tag -> {
      Matcher name = CLASS.matcher(tag.group(2)), function = FUNCTION.matcher(tag.group(2));
      return tag.group(1) + (name.find() ? "." + name.group(1).strip().replaceAll("\\s+", ".").replaceAll("\\d{5,}", "#") : "")
          + (function.find() ? "[" + function.group(1) + "()]" : "");
    }).collect(Collectors.joining(" "));
    return outline.substring(0, Math.min(outline.length(), MAX_OUTLINE));
  }
}
