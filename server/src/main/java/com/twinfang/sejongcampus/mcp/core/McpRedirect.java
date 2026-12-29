package com.twinfang.sejongcampus.mcp.core;

import java.net.URI;
import java.net.URISyntaxException;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import lombok.experimental.UtilityClass;
import org.springframework.web.util.UriComponentsBuilder;
import org.springframework.web.util.UriUtils;

/** 허용한 뒤 AI 앱으로 돌아갈 주소 */
@UtilityClass
public class McpRedirect {

  private static final Set<String> LOCAL_HOSTS = Set.of("localhost", "127.0.0.1", "[::1]");
  private static final int MAX_LENGTH = 500;

  /** https이거나 학생 컴퓨터에서 도는 앱의 주소만 받는다. 사람이 다른 사이트로 읽을 수 있는 user@host 꼴은 받지 않는다 */
  public boolean isAllowed(String uri) {
    return parse(uri)
        .filter(it -> uri.length() <= MAX_LENGTH && it.getHost() != null && it.getRawUserInfo() == null && it.getRawFragment() == null)
        .filter(it -> "https".equals(it.getScheme()) || "http".equals(it.getScheme()) && isLocal(it.getHost()))
        .isPresent();
  }

  public boolean isLocal(String host) {
    return LOCAL_HOSTS.contains(host);
  }

  public String host(String uri) {
    return parse(uri).map(URI::getHost).orElse("");
  }

  /** 앱은 켤 때마다 다른 포트를 쓴다. 라이브러리는 127.0.0.1의 포트만 넘겨 주어서 localhost도 같게 본다 */
  public boolean isSameLocalhost(String registered, String requested) {
    return "localhost".equals(host(requested)) && "localhost".equals(host(registered)) && withoutPort(registered).equals(withoutPort(requested));
  }

  /** iss는 다른 인가 서버의 응답을 끼워 넣지 못하게 앱이 확인하는 값이다(RFC 9207) */
  public String withParameters(String uri, String issuer, String state, Map<String, String> parameters) {
    UriComponentsBuilder builder = UriComponentsBuilder.fromUriString(uri);
    parameters.forEach((name, value) -> builder.queryParam(name, UriUtils.encode(value, StandardCharsets.UTF_8)));
    if (state != null) {
      builder.queryParam("state", UriUtils.encode(state, StandardCharsets.UTF_8));
    }
    return builder.queryParam("iss", UriUtils.encode(issuer, StandardCharsets.UTF_8)).build(true).toUriString();
  }

  private String withoutPort(String uri) {
    return UriComponentsBuilder.fromUriString(uri).port(null).build().toUriString();
  }

  private Optional<URI> parse(String uri) {
    try {
      return Optional.of(new URI(uri));
    } catch (URISyntaxException e) {
      return Optional.empty();
    }
  }
}
