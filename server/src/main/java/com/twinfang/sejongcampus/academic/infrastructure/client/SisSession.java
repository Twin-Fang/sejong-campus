package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.auth.core.SchoolLoginRejectedException;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import java.io.IOException;
import java.net.CookieManager;
import java.net.HttpCookie;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import kr.suhsaechan.sejongpeia.auth.model.SejongSisSchoolFields;
import kr.suhsaechan.sejongpeia.auth.model.SisRunValues;
import kr.suhsaechan.sejongpeia.auth.parser.SejongSisParser;
import kr.suhsaechan.sejongpeia.common.util.SejongTlsSupport;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

// 본인 계정으로 로그인한 학사정보시스템 접속 하나. 라이브러리가 로그인한 세션을 내주지 않아 직접 로그인한다
// 화면은 메뉴 목록을 받고 화면 열기를 요청해야 조회할 수 있다
public class SisSession {

  private static final String PORTAL_URL = "https://portal.sejong.ac.kr";
  private static final String SIS_URL = "https://sjpt.sejong.ac.kr";
  private static final String SSO_PATH = "/main/view/Login/doSsoLogin.do?p=";
  private static final String SYSTEM = "SCH";
  private static final String USER_AGENT = "sejong-campus";
  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(15);
  private static final Pattern LOGIN_RESULT = Pattern.compile("var\\s+result\\s*=\\s*'([^']*)'");

  private final SchoolGate schoolGate;
  private final JsonMapper jsonMapper;
  private final SejongSisParser parser = new SejongSisParser();
  private final CookieManager cookies = new CookieManager();
  private final HttpClient httpClient;
  private final SisRunValues runValues;
  private final SejongSisSchoolFields schoolFields;
  private final JsonNode menus;
  private final JsonNode serviceUser;
  private final Instant connectedAt = Instant.now();

  SisSession(SchoolGate schoolGate, JsonMapper jsonMapper, String studentId, String password) {
    this.schoolGate = schoolGate;
    this.jsonMapper = jsonMapper;
    // 포털이 구형 암호 방식만 받는다
    SejongTlsSupport.ensureLegacyCipherEnabled();
    this.httpClient = HttpClient.newBuilder()
        .version(HttpClient.Version.HTTP_1_1)
        .followRedirects(HttpClient.Redirect.NORMAL)
        .cookieHandler(cookies)
        .connectTimeout(CONNECT_TIMEOUT)
        .build();
    login(studentId, password);
    String userInfo = post("/main/sys/UserInfo/initUserInfo.do", runParams("", "", ""), Map.of());
    this.runValues = parser.parseRunValues(userInfo);
    this.schoolFields = parser.parseSchoolFields(userInfo);
    this.serviceUser = jsonMapper.readTree(userInfo).findParent("STATUS_DIV_CD");
    this.menus = jsonMapper.readTree(post("/main/view/Menu/doListUserMenuListLeft.do", runParams(runValues.loginDate()),
        Map.of("dm_ReqLeftMenu", Map.of(
            "MENU_SYS_ID", schoolFields.menuSystemId(), "SYSTEM_DIV", SYSTEM, "MENU_SYS_NM", schoolFields.menuSystemName()))))
        .path("dl_UserMenuListLeft");
  }

  // 화면을 연 뒤의 요청에 붙이는 값
  record Screen(String module, String name, Map<String, String> params) {
  }

  // module은 "sug", name은 "SugRecordQ"처럼 화면 주소에 쓰이는 이름이다
  Screen open(String module, String name) {
    return new Screen(module, name, openScreen(SYSTEM, findMenuKey("/sch/modules/%s/%s.xml".formatted(module, name))));
  }

  // 학생서비스처럼 학사 밖의 화면은 system과 화면 키를 바로 준다
  public Map<String, String> openScreen(String system, String programKey) {
    Map<String, String> params = new LinkedHashMap<>();
    params.put("_runPgmKey", programKey);
    params.put("_runSysKey", system);
    params.putAll(runParams(runValues.loginDate()));
    Map<String, String> openParams = new LinkedHashMap<>(params);
    openParams.put("pbForceLog", "false");
    String opened = post("/main/sys/UserRole/initUserRole.do", openParams, openParams);
    params.put("_runPgLoginDt", parser.parseScreenLoginDate(opened));
    return params;
  }

  public JsonNode request(String path, Map<String, String> screenParams, Object body) {
    return jsonMapper.readTree(post(path, screenParams, body));
  }

  public String studentId() {
    return runValues.userNumber();
  }

  // 포털에 로그인한 쿠키를 함께 쓰는 학교의 다른 사이트(학술정보원)에 요청할 때 쓴다
  public HttpClient portalClient() {
    return httpClient;
  }

  public Instant connectedAt() {
    return connectedAt;
  }

  // 학생서비스 화면이 쓰는 본인 정보(이름, 소속, 신분)
  public JsonNode serviceUser() {
    return serviceUser;
  }

  // conditions에 본인의 조직과 학번을 더해 조회한다. extra는 화면마다 함께 보내는 나머지 묶음이다
  JsonNode search(Screen screen, String action, Map<String, String> conditions, Map<String, Object> extra) {
    Map<String, String> search = new LinkedHashMap<>(conditions);
    search.put("ORGN_CLSF_CD", schoolFields.organizationClassificationCode());
    search.put("STUDENT_NO", runValues.userNumber());
    Map<String, Object> body = new LinkedHashMap<>(extra);
    body.put("dm_search", search);
    return jsonMapper.readTree(
        post("/sch/sch/%s/%s/%s.do".formatted(screen.module(), screen.name(), action), screen.params(), body));
  }

  JsonNode search(String module, String name, Map<String, String> conditions) {
    JsonNode rows = search(open(module, name), "doList", conditions, Map.of());
    if (!rows.path("dl_main").isArray()) {
      throw new IllegalStateException("학사정보시스템 응답에 목록이 없습니다");
    }
    return rows;
  }

  JsonNode getStudent(Screen screen) {
    return jsonMapper.readTree(post("/sch/sch/sys/SchStudentBaseInfo/doStudent.do", screen.params(), Map.of("dm_reqKey", Map.of(
        "keyOrgnClsfCd", schoolFields.organizationClassificationCode(), "keyStudentNo", runValues.userNumber(),
        "keyStudentImagPath", "", "keyYear", "", "keySmtCd", "")))).path("dl_main").path(0);
  }

  // 메뉴 키는 학부생과 대학원생이 달라 화면 파일의 주소로 찾는다
  private String findMenuKey(String path) {
    for (JsonNode menu : menus) {
      if (path.equals(menu.path("PGM_FULL_PATH_URL").asString(""))) {
        return menu.path("KEY_PG_ID").asString();
      }
    }
    throw new IllegalStateException("학사정보시스템에 이 화면의 메뉴가 없습니다");
  }

  private void login(String studentId, String password) {
    HttpCookie initial = new HttpCookie("chknos", "false");
    initial.setPath("/");
    initial.setVersion(0);
    cookies.getCookieStore().add(URI.create(PORTAL_URL), initial);
    Map<String, String> form = new LinkedHashMap<>();
    form.put("mainLogin", "N");
    form.put("rtUrl", SIS_URL.replace("https://", "") + SSO_PATH);
    form.put("id", studentId);
    form.put("password", password);
    String page = send(request(PORTAL_URL + "/jsp/login/login_action.jsp")
        .header("Referer", PORTAL_URL)
        .header("Content-Type", "application/x-www-form-urlencoded")
        .POST(BodyPublishers.ofString(form.entrySet().stream()
            .map(entry -> entry.getKey() + "=" + encode(entry.getValue()))
            .collect(Collectors.joining("&")))));
    Matcher result = LOGIN_RESULT.matcher(page);
    if (!result.find()) {
      throw new IllegalStateException("학사정보시스템 로그인 결과를 읽지 못했습니다");
    }
    // 틀린 비밀번호, 잠긴 계정, 끝난 계정이 모두 OK가 아닌 값으로 온다
    if (!"OK".equals(result.group(1))) {
      throw new SchoolLoginRejectedException();
    }
    send(request(SIS_URL + SSO_PATH).header("Referer", PORTAL_URL).GET());
  }

  private String post(String path, Map<String, String> params, Object body) {
    String addParam = Base64.getEncoder().encodeToString(
        encode(jsonMapper.writeValueAsString(params)).getBytes(StandardCharsets.UTF_8));
    String json = send(request(SIS_URL + path + "?addParam=" + encode(addParam))
        .header("Accept", "application/json")
        .header("Content-Type", "application/json; charset=\"UTF-8\"")
        .header("Referer", SIS_URL + SSO_PATH)
        .header("Origin", SIS_URL)
        .POST(BodyPublishers.ofString(jsonMapper.writeValueAsString(body))));
    // 오류도 200으로 온다
    parser.ensureLoggedIn(json);
    return json;
  }

  private String send(HttpRequest.Builder request) {
    try {
      HttpResponse<String> response = schoolGate.send(httpClient, request.build());
      if (response.statusCode() != 200) {
        throw new IllegalStateException("학사정보시스템이 " + response.statusCode() + "로 답했습니다");
      }
      return response.body();
    } catch (IOException e) {
      throw new IllegalStateException("학사정보시스템에 연결하지 못했습니다", e);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException("학사정보시스템 요청이 중단됐습니다", e);
    }
  }

  private HttpRequest.Builder request(String url) {
    return HttpRequest.newBuilder(URI.create(url)).timeout(READ_TIMEOUT).header("User-Agent", USER_AGENT);
  }

  private Map<String, String> runParams(String loginDate) {
    return runParams(runValues.userNumber(), loginDate, runValues.sessionKey());
  }

  private Map<String, String> runParams(String userNumber, String loginDate, String sessionKey) {
    Map<String, String> params = new LinkedHashMap<>();
    params.put("_runIntgUsrNo", userNumber);
    params.put("_runPgLoginDt", loginDate);
    params.put("_runningSejong", sessionKey);
    return params;
  }

  private static String encode(String value) {
    return URLEncoder.encode(value, StandardCharsets.UTF_8);
  }
}
