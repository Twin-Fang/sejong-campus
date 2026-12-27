package com.twinfang.sejongcampus.ecampus.infrastructure.client;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSessionStore;
import com.twinfang.sejongcampus.auth.application.service.ReviewAccount;
import com.twinfang.sejongcampus.auth.application.service.SchoolCredentialService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Article;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Course;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.CourseHome;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Post;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Task;
import com.twinfang.sejongcampus.ecampus.infrastructure.client.EcampusParser.UnreadableException;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.io.IOException;
import java.net.CookieManager;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse;
import java.net.http.HttpResponse.BodyHandlers;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Semaphore;
import java.util.function.Function;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/**
 * 집현캠퍼스에 본인 계정으로 접속해 읽는다. 접속은 메모리에만 두고, 끊기면 저장한 비밀번호로 한 번 다시 잇는다.
 * 영상과 퀴즈 화면은 열기만 해도 출석과 응시 기록이 남으므로 ALLOWED에 없는 주소는 요청하지 않는다.
 * 화면에 이름과 학번이 있어 응답과 주소의 값을 로그에 남기지 않는다
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EcampusClient {

  private static final String LOGIN_PAGE = "/login.php";
  private static final String LOGIN = "/login/index.php";
  private static final Pattern ALLOWED = Pattern.compile("/dashboard\\.php|/course/view\\.php\\?id=\\d+|/mod/assign/index\\.php\\?id=\\d+"
      + "|/mod/ubboard/view\\.php\\?id=\\d+&ls=\\d+|/mod/ubboard/article\\.php\\?id=\\d+&bwid=\\d+");
  private static final Pattern SSO_FIELD = Pattern.compile("name=\"ssoGubun\"[^>]*value=\"([^\"]*)\"");
  private static final Pattern TYPE_FIELD = Pattern.compile("name=\"type\"[^>]*value=\"([^\"]*)\"");
  private static final Pattern ERROR_CODE = Pattern.compile("[?&]errorcode=(\\d+)");
  // Moodle은 아이디나 비밀번호가 맞지 않으면 3이다. 학교의 인증 서버가 멈춰도 3이라 이것만으로 거절이라고 보지 않는다
  private static final String LOGIN_FAILED = "3";
  private static final int MAX_LOGIN_REDIRECTS = 6;
  private static final int BOARD_SIZE = 100;
  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(20);
  private static final Duration IDLE_LIMIT = Duration.ofHours(2);
  // 학교에 무리를 주지 않게 모든 요청이 함께 지킨다
  private static final int CONCURRENT_REQUESTS = 2;
  private static final long REQUEST_GAP_MILLIS = 300;

  private record Session(CookieManager cookies, Instant usedAt) {
  }

  private final SchoolCredentialService schoolCredentialService;
  private final SisSessionStore sisSessionStore;
  private final MemberService memberService;
  private final ReviewAccount reviewAccount;
  @Value("${app.ecampus.base-url:https://ecampus.sejong.ac.kr}")
  private String baseUrl;

  private final Map<UUID, Session> sessions = new ConcurrentHashMap<>();
  private final Semaphore requests = new Semaphore(CONCURRENT_REQUESTS, true);
  // 접속마다 HttpClient를 만들면 스레드도 함께 늘어, 하나를 같이 쓰고 쿠키만 회원마다 둔다
  private final HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1)
      .followRedirects(HttpClient.Redirect.NEVER).connectTimeout(CONNECT_TIMEOUT).build();

  public List<Course> getCourses(UUID memberId) {
    return read(memberId, "/dashboard.php", EcampusParser::readCourses);
  }

  public CourseHome getCourseHome(UUID memberId, long courseId) {
    return read(memberId, "/course/view.php?id=" + courseId, EcampusParser::readCourseHome);
  }

  public List<Task> getAssignments(UUID memberId, long courseId) {
    return read(memberId, "/mod/assign/index.php?id=" + courseId, EcampusParser::readAssignments);
  }

  /** 새 글부터 100개까지 */
  public List<Post> getPosts(UUID memberId, long boardId) {
    return read(memberId, "/mod/ubboard/view.php?id=%d&ls=%d".formatted(boardId, BOARD_SIZE), EcampusParser::readPosts);
  }

  public Article getArticle(UUID memberId, long boardId, long articleId) {
    return read(memberId, "/mod/ubboard/article.php?id=%d&bwid=%d".formatted(boardId, articleId), EcampusParser::readArticle);
  }

  /** 학생이 브라우저로 열 주소. 영상은 바로 열지 않고 과목 화면의 그 자리를 연다 */
  public String courseUrl(long courseId, Long moduleId) {
    return baseUrl + "/course/view.php?id=" + courseId + (moduleId == null ? "" : "#module-" + moduleId);
  }

  public String articleUrl(long boardId, long articleId) {
    return baseUrl + "/mod/ubboard/article.php?id=%d&bwid=%d".formatted(boardId, articleId);
  }

  public String moduleUrl(String module, long moduleId) {
    return baseUrl + "/mod/%s/view.php?id=%d".formatted(module, moduleId);
  }

  public void disconnect(UUID memberId) {
    sessions.remove(memberId);
  }

  private <T> T read(UUID memberId, String path, Function<String, T> parser) {
    try {
      return parser.apply(get(memberId, path));
    } catch (UnreadableException e) {
      log.error("집현캠퍼스 화면을 읽지 못했습니다: {}", e.getMessage());
      throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
    }
  }

  private String get(UUID memberId, String path) {
    if (!ALLOWED.matcher(path).matches()) {
      throw new IllegalArgumentException("집현캠퍼스에서 열지 않는 화면입니다");
    }
    Session current = sessions.get(memberId);
    if (current != null) {
      String page = getOrNull(current.cookies(), path);
      if (page != null) {
        sessions.computeIfPresent(memberId, (id, session) -> new Session(session.cookies(), Instant.now()));
        return page;
      }
      log.info("집현캠퍼스 접속이 끊겨 다시 잇습니다");
      sessions.computeIfPresent(memberId, (id, session) -> session.cookies() == current.cookies() ? null : session);
    }
    String page = getOrNull(connect(memberId), path);
    if (page == null) {
      // 방금 이은 접속도 받아 주지 않으면 비밀번호를 다시 받아도 소용없다
      sessions.remove(memberId);
      log.warn("방금 이은 집현캠퍼스 접속을 받아 주지 않았습니다");
      throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
    }
    return page;
  }

  // 접속이 끊겨 로그인 화면으로 넘기면 null
  private String getOrNull(CookieManager cookies, String path) {
    HttpResponse<String> response = send(cookies, request(path).GET());
    if (response.statusCode() == 200) {
      return response.body();
    }
    if (location(response).contains("/login")) {
      return null;
    }
    log.warn("집현캠퍼스가 {}로 답했습니다", response.statusCode());
    throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
  }

  private CookieManager connect(UUID memberId) {
    reviewAccount.requireSchoolAccount(memberService.getMember(memberId).getStudentId());
    sessions.values().removeIf(session -> session.usedAt().plus(IDLE_LIMIT).isBefore(Instant.now()));
    try {
      return schoolCredentialService.login(memberId, (studentId, password) -> {
        Session already = sessions.get(memberId);
        if (already != null) {
          return already.cookies();
        }
        CookieManager cookies = login(studentId, password);
        sessions.put(memberId, new Session(cookies, Instant.now()));
        log.info("집현캠퍼스에 접속했습니다");
        return cookies;
      });
    } catch (CustomException e) {
      throw e;
    } catch (RuntimeException e) {
      // 응답이나 입력값이 섞일 수 있는 예외 메시지는 남기지 않는다
      log.warn("집현캠퍼스에 접속하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
    }
  }

  private CookieManager login(String studentId, String password) {
    CookieManager cookies = new CookieManager();
    String form = send(cookies, request(LOGIN_PAGE).GET()).body();
    Matcher sso = SSO_FIELD.matcher(form), type = TYPE_FIELD.matcher(form);
    if (!sso.find() || !type.find()) {
      log.error("집현캠퍼스 로그인 화면을 읽지 못했습니다");
      throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
    }
    HttpResponse<String> response = send(cookies, request(LOGIN)
        .header("Referer", baseUrl + LOGIN_PAGE)
        .header("Content-Type", "application/x-www-form-urlencoded")
        .POST(BodyPublishers.ofString(Map.of("ssoGubun", sso.group(1), "type", type.group(1), "username", studentId, "password", password)
            .entrySet().stream().map(entry -> entry.getKey() + "=" + URLEncoder.encode(entry.getValue(), StandardCharsets.UTF_8))
            .collect(Collectors.joining("&")))));
    for (int i = 0; i < MAX_LOGIN_REDIRECTS && !location(response).isEmpty(); i++) {
      Matcher error = ERROR_CODE.matcher(location(response));
      if (error.find()) {
        log.warn("집현캠퍼스 로그인이 되지 않았습니다: errorcode {}", error.group(1));
        if (LOGIN_FAILED.equals(error.group(1))) {
          // 비밀번호가 틀렸는지는 포털이 분명하게 답한다. 거절이면 여기서 SchoolLoginRejectedException이 난다
          sisSessionStore.connect(studentId, password);
        }
        throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
      }
      URI next = response.uri().resolve(location(response));
      if (!URI.create(baseUrl).getHost().equals(next.getHost()) || !next.getPath().matches("/?|/login\\.php|/login/index\\.php|/dashboard\\.php")) {
        break;
      }
      response = send(cookies, HttpRequest.newBuilder(next).timeout(READ_TIMEOUT).header("User-Agent", "sejong-campus").GET());
    }
    return cookies;
  }

  private HttpResponse<String> send(CookieManager cookies, HttpRequest.Builder request) {
    boolean acquired = false;
    try {
      requests.acquire();
      acquired = true;
      cookies.get(request.build().uri(), Map.of()).getOrDefault("Cookie", List.of()).forEach(cookie -> request.header("Cookie", cookie));
      HttpResponse<String> response = http.send(request.build(), BodyHandlers.ofString());
      cookies.put(response.uri(), response.headers().map());
      Thread.sleep(REQUEST_GAP_MILLIS);
      log.debug("집현캠퍼스 {} {} {}", response.request().method(), response.uri().getPath(), response.statusCode());
      if (response.statusCode() >= 500) {
        log.warn("집현캠퍼스가 {}로 답했습니다", response.statusCode());
        throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
      }
      return response;
    } catch (IOException e) {
      log.warn("집현캠퍼스에 연결하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new CustomException(ErrorCode.ECAMPUS_UNAVAILABLE);
    } finally {
      if (acquired) {
        requests.release();
      }
    }
  }

  private HttpRequest.Builder request(String path) {
    return HttpRequest.newBuilder(URI.create(baseUrl + path)).timeout(READ_TIMEOUT).header("User-Agent", "sejong-campus");
  }

  private static String location(HttpResponse<String> response) {
    return response.headers().firstValue("Location").orElse("");
  }
}
