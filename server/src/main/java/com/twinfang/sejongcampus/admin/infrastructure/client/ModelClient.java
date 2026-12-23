package com.twinfang.sejongcampus.admin.infrastructure.client;

import com.twinfang.sejongcampus.common.infrastructure.config.WorkerApiProperties;
import java.time.Duration;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

// AI 서버 주소와 키는 워커에만 있어 모델 목록은 워커를 거쳐 읽는다
@Slf4j
@Component
public class ModelClient {

  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(2);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(8);

  private final RestClient restClient;

  private record ModelsResponse(List<String> models) {
  }

  public ModelClient(WorkerApiProperties properties) {
    // JDK HttpClient는 HTTP/2 전환을 시도해 uvicorn과 맞지 않으므로 HTTP/1.1만 쓰는 구현을 고른다
    SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
    requestFactory.setConnectTimeout(CONNECT_TIMEOUT);
    requestFactory.setReadTimeout(READ_TIMEOUT);
    this.restClient = RestClient.builder()
        .baseUrl(properties.baseUrl())
        .defaultHeader("X-API-Key", properties.apiKey())
        .requestFactory(requestFactory)
        .build();
  }

  // 설정 화면은 목록 없이도 열려야 하므로 실패하면 빈 목록이다
  public List<String> getModels() {
    try {
      return restClient.get().uri("/models").retrieve().requiredBody(ModelsResponse.class).models();
    } catch (RestClientException e) {
      log.warn("모델 목록을 읽지 못했습니다: {}", e.getClass().getSimpleName());
      return List.of();
    }
  }

  public boolean isUp() {
    try {
      restClient.get().uri("/health").retrieve().toBodilessEntity();
      return true;
    } catch (RestClientException e) {
      log.warn("워커 상태를 확인하지 못했습니다: {}", e.getClass().getSimpleName());
      return false;
    }
  }
}
