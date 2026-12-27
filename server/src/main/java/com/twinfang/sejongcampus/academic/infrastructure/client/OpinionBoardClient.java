package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.academic.infrastructure.client.EvaluationClient.BoardCourse;
import com.twinfang.sejongcampus.academic.infrastructure.client.EvaluationClient.Opened;
import com.twinfang.sejongcampus.evaluation.core.Opinion;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import java.io.IOException;
import java.net.CookieManager;
import java.net.HttpCookie;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.web.util.HtmlUtils;

// 강의의견을 받는 학교 게시판(home.sejong.ac.kr). 포털에 로그인한 쿠키로 들어간다
@Component
@RequiredArgsConstructor
public class OpinionBoardClient {

  private static final String BOARD_URL = "https://home.sejong.ac.kr";
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(15);
  private static final String TITLE = "강의의견";

  private final SchoolGate schoolGate;
  private final EvaluationClient evaluationClient;

  // 쓰기 화면이 열리는 것까지 확인한 뒤에 부르는 값. 여기까지는 학교에 아무것도 남지 않는다
  public record Ready(Map<String, String> course) {
  }

  public Ready prepare(SisSession session, Opened opened, String courseNumber, String section) {
    BoardCourse course = evaluationClient.findBoardCourse(opened, courseNumber, section);
    Map<String, String> params = new LinkedHashMap<>();
    params.put("y", course.year());
    params.put("s", course.term());
    params.put("o", course.organization());
    params.put("d", course.department());
    params.put("c", course.courseNumber());
    params.put("cl", course.section());
    StringBuilder query = new StringBuilder();
    params.forEach((name, value) -> query.append(query.isEmpty() ? "?" : "&").append(name).append("=")
        .append(URLEncoder.encode(value, StandardCharsets.UTF_8)));
    keepLoginCookies(session, send(session, request("/cqiloginprocess.do" + query).GET()));
    String page = send(session, request("/cqiboardwrite.do" + query).GET()).body();
    if (!page.contains("cqiboardprocess.do")) {
      throw new IllegalStateException("강의의견 쓰기 화면을 열지 못했습니다");
    }
    return new Ready(params);
  }

  // 학교에 실제로 글이 올라간다
  public void write(SisSession session, Ready ready, Opinion opinion) {
    Map<String, String> fields = new LinkedHashMap<>();
    fields.put("searchField", "");
    fields.put("searchValue", "");
    fields.put("searchRead", "");
    fields.put("currentPage", "1");
    fields.putAll(ready.course());
    fields.put("mode", "I");
    fields.put("title", TITLE);
    fields.put("top_yn", "N");
    fields.put("user_gubun", "S");
    fields.put("cb_secret_yn", opinion.secret() ? "Y" : "N");
    fields.put("cb_open_yn", opinion.anonymous() ? "Y" : "N");
    fields.put("content", toHtml(opinion));
    String boundary = "----sejongcampus" + UUID.randomUUID();
    StringBuilder body = new StringBuilder();
    fields.forEach((name, value) -> body.append("--").append(boundary)
        .append("\r\nContent-Disposition: form-data; name=\"").append(name).append("\"\r\n\r\n").append(value).append("\r\n"));
    for (int i = 1; i <= 3; i++) {
      body.append("--").append(boundary).append("\r\nContent-Disposition: form-data; name=\"uploadFile").append(i)
          .append("\"; filename=\"\"\r\nContent-Type: application/octet-stream\r\n\r\n\r\n");
    }
    body.append("--").append(boundary).append("--\r\n");
    send(session, request("/cqiboardprocess.do").header("Content-Type", "multipart/form-data; boundary=" + boundary)
        .POST(BodyPublishers.ofString(body.toString(), StandardCharsets.UTF_8)));
  }

  // 게시판이 로그인 쿠키의 domain을 점 없이 sejong.ac.kr로 준다. 브라우저는 받지만 Java는 버려서 직접 넣는다
  private void keepLoginCookies(SisSession session, HttpResponse<String> response) {
    CookieManager cookies = (CookieManager) session.portalClient().cookieHandler().orElseThrow();
    response.headers().allValues("Set-Cookie").stream().flatMap(header -> HttpCookie.parse(header).stream())
        .forEach(cookie -> cookies.getCookieStore().add(response.uri(), cookie));
  }

  private String toHtml(Opinion opinion) {
    return "<p>- 강의에서 좋았던 점 (20자 이상) : " + escape(opinion.good()) + "</p><p><br></p>"
        + "<p>- 강의에서 개선할 점 (20자 이상) : " + escape(opinion.improve()) + "</p><p><br></p>"
        + "<p>- 기타 의견 (선택 사항) : " + escape(opinion.extra()) + "</p>";
  }

  private String escape(String text) {
    return HtmlUtils.htmlEscape(text.strip(), "UTF-8").replaceAll("\\R", "<br>");
  }

  private HttpRequest.Builder request(String path) {
    return HttpRequest.newBuilder(URI.create(BOARD_URL + path)).timeout(READ_TIMEOUT)
        .header("User-Agent", "sejong-campus").header("Referer", BOARD_URL);
  }

  private HttpResponse<String> send(SisSession session, HttpRequest.Builder request) {
    try {
      HttpResponse<String> response = schoolGate.send(session.portalClient(), request.build());
      if (response.statusCode() != 200) {
        throw new IllegalStateException("강의의견 게시판이 " + response.statusCode() + "로 답했습니다");
      }
      return response;
    } catch (IOException e) {
      throw new IllegalStateException("강의의견 게시판에 연결하지 못했습니다", e);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException("강의의견 게시판 요청이 중단됐습니다", e);
    }
  }
}
