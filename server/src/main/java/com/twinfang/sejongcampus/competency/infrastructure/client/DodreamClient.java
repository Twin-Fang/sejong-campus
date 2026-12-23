package com.twinfang.sejongcampus.competency.infrastructure.client;

import com.twinfang.sejongcampus.competency.core.Competency;
import com.twinfang.sejongcampus.competency.core.Competency.Score;
import java.time.Duration;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.json.JsonMapper;

// 두드림에 본인 계정으로 로그인해 역량 점수를 읽는다. 점수만 주는 API가 없어 화면에 실린 차트 데이터를 읽는다
@Component
public class DodreamClient {

  private static final String BASE_URL = "https://do.sejong.ac.kr";
  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(15);

  private static final Pattern CATEGORIES = Pattern.compile("categories:\\[(\"[^\\]]+\")\\]");
  private static final String SERIES = "\\{\"name\":\"%s\",\"data\":\\[([^\\]]+)\\]\\}";

  private final RestClient restClient;
  private final JsonMapper jsonMapper;

  public DodreamClient(JsonMapper jsonMapper) {
    this.jsonMapper = jsonMapper;
    SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
    requestFactory.setConnectTimeout(CONNECT_TIMEOUT);
    requestFactory.setReadTimeout(READ_TIMEOUT);
    this.restClient = RestClient.builder().baseUrl(BASE_URL).requestFactory(requestFactory).build();
  }

  public Competency getCompetency(String studentId, String password) {
    String html = restClient.get().uri("/ko/mypage/essential")
        .header(HttpHeaders.COOKIE, login(studentId, password))
        .retrieve().requiredBody(String.class);
    return parse(html);
  }

  private String login(String studentId, String password) {
    MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
    form.add("email", studentId);
    form.add("password", password);
    ResponseEntity<String> response = restClient.post().uri("/ko/process/member/login")
        .contentType(MediaType.APPLICATION_FORM_URLENCODED)
        .body(form)
        .retrieve().toEntity(String.class);
    // 두드림이 application/json이 아니라 text/json으로 답해 문자열로 받아 읽는다
    // 다른 기기에서 쓰는 중이면 실패로 온다. 그 접속을 끊지 않고 다음 로그인 때 다시 받는다
    if (response.getBody() == null || !jsonMapper.readTree(response.getBody()).path("success").asBoolean()) {
      throw new IllegalStateException("두드림 로그인이 거절됐습니다");
    }
    return String.join("; ", response.getHeaders().getOrEmpty(HttpHeaders.SET_COOKIE).stream()
        .map(cookie -> cookie.split(";", 2)[0]).toList());
  }

  private Competency parse(String html) {
    List<String> names = Stream.of(find(CATEGORIES, html).split(",")).map(name -> name.replace("\"", "").strip()).toList();
    List<Double> mine = series(html, "나의역량");
    List<Double> major = series(html, "학과평균");
    List<Double> grade = series(html, "동일학년 전체평균");
    List<Double> gradeMajor = series(html, "동일학년 학과평균");
    if (Stream.of(mine, major, grade, gradeMajor).anyMatch(values -> values.size() != names.size())) {
      throw new IllegalStateException("두드림 역량 항목의 수가 맞지 않습니다");
    }
    return new Competency(IntStream.range(0, names.size())
        .mapToObj(i -> new Score(names.get(i), mine.get(i).intValue(), major.get(i), grade.get(i), gradeMajor.get(i)))
        .toList());
  }

  private List<Double> series(String html, String name) {
    String values = find(Pattern.compile(SERIES.formatted(Pattern.quote(name))), html);
    return Stream.of(values.split(",")).map(Double::valueOf).toList();
  }

  private String find(Pattern pattern, String html) {
    Matcher matcher = pattern.matcher(html);
    if (!matcher.find()) {
      throw new IllegalStateException("두드림 화면에서 역량 점수를 찾지 못했습니다");
    }
    return matcher.group(1);
  }
}
