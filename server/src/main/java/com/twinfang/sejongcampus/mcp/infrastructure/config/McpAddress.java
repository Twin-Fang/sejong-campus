package com.twinfang.sejongcampus.mcp.infrastructure.config;

import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.util.UriComponentsBuilder;

/** 밖에서 부르는 서버와 웹의 주소. 새 설정을 두지 않고 파일 주소와 웹 주소에서 얻는다 */
@Component
public class McpAddress {

  public static final String ENDPOINT = "/mcp";
  public static final String RESOURCE_METADATA = "/.well-known/oauth-protected-resource";

  private final String issuer;
  private final String web;

  public McpAddress(FileProperties fileProperties, @Value("${app.web.allowed-origins}") List<String> webOrigins) {
    this.issuer = UriComponentsBuilder.fromUriString(fileProperties.publicBaseUrl()).replacePath(null).build().toUriString();
    this.web = webOrigins.getFirst();
  }

  public String issuer() {
    return issuer;
  }

  /** 학생이 AI 앱에 넣는 주소이자 토큰을 쓸 수 있는 유일한 곳 */
  public String resource() {
    return issuer + ENDPOINT;
  }

  public String resourceMetadata() {
    return issuer + RESOURCE_METADATA + ENDPOINT;
  }

  /** 로그인하고 허용하는 웹 화면 */
  public String consentPage() {
    return web + "/ai/connect";
  }

  /** from=ai가 있으면 웹이 초안을 확인하라는 안내를 함께 보인다 */
  public String quizEdit(Object quizId) {
    return web + "/quizzes/" + quizId + "?from=ai";
  }
}
