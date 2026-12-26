package com.twinfang.sejongcampus.shop.infrastructure.client;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.net.http.HttpClient;
import java.net.http.HttpClient.Redirect;
import java.time.Duration;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpHeaders;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

/**
 * 카카오 로컬 API의 키워드로 장소 검색. https://developers.kakao.com/docs/ko/local/dev-guide#search-by-keyword
 * 약관 때문에 받은 것은 부른 요청의 답으로만 쓰고 DB, 캐시, 로그에 남기지 않는다
 */
@Slf4j
@Component
public class KakaoLocalClient {

  /** 카카오는 한 검색에 45곳까지만 준다 */
  public static final int MAX_PAGES = 3;

  private static final String BASE_URL = "https://dapi.kakao.com";
  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(2);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(3);
  // web/lib/kakao.ts와 같아야 웹에서 고른 가게가 앱에서도, 앱에서 고른 가게가 웹에서도 나온다. 학교에서 3km까지 정확도 순으로 15곳씩 찾는다
  private static final String SEARCH = "/v2/local/search/keyword.json?query={query}&x=127.0739&y=37.5503&radius=3000&sort=accuracy&size=15&page={page}";

  private final RestClient restClient;
  private final SettingService settingService;

  public record Found(String id, String place_name, String road_address_name, String address_name, double x, double y) {
  }

  public record Meta(boolean is_end) {
  }

  public record Page(List<Found> documents, Meta meta) {
  }

  public KakaoLocalClient(SettingService settingService) {
    // 키를 다른 곳에 보내지 않게 옮겨 가라는 답은 따르지 않는다
    JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(
        HttpClient.newBuilder().connectTimeout(CONNECT_TIMEOUT).followRedirects(Redirect.NEVER).build());
    requestFactory.setReadTimeout(READ_TIMEOUT);
    this.restClient = RestClient.builder().baseUrl(BASE_URL).requestFactory(requestFactory).build();
    this.settingService = settingService;
  }

  /** 등록한 REST API 키. 없으면 SHOP_SEARCH_OFF를 던진다 */
  public String requireKey() {
    return settingService.getSecret(SettingDefinition.SHOP_KAKAO_API_KEY).orElseThrow(() -> new CustomException(ErrorCode.SHOP_SEARCH_OFF));
  }

  /** 답을 받지 못하면 SHOP_SEARCH_UNAVAILABLE을 던진다 */
  public Page search(String key, String query, int page) {
    try {
      Page found = restClient.get().uri(SEARCH, query, page).header(HttpHeaders.AUTHORIZATION, "KakaoAK " + key).retrieve().body(Page.class);
      if (found != null && found.documents() != null && found.meta() != null) {
        return found;
      }
      log.warn("카카오 장소 검색의 답이 비어 있습니다");
    } catch (RestClientResponseException e) {
      // 답의 본문과 검색어는 남기지 않는다. 401은 키, 429는 하루 이용량을 확인한다
      log.warn("카카오가 장소 검색을 거절했습니다: {}", e.getStatusCode().value());
    } catch (RestClientException e) {
      log.warn("카카오 장소 검색의 답을 받지 못했습니다: {}", e.getClass().getSimpleName());
    }
    throw new CustomException(ErrorCode.SHOP_SEARCH_UNAVAILABLE);
  }
}
