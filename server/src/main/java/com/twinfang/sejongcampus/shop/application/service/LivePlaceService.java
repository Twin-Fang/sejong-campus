package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.shop.application.dto.response.LivePlaceResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.LivePlacesResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.LiveShopResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.LiveShopResponse.State;
import com.twinfang.sejongcampus.shop.infrastructure.client.KakaoLocalClient;
import com.twinfang.sejongcampus.shop.infrastructure.client.KakaoLocalClient.Page;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository.PlaceKey;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopSearchCountRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopSearchCountRepository.SearchCount;
import jakarta.annotation.PreDestroy;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 카카오맵의 웹 SDK를 쓸 수 없는 앱 대신 가게를 찾는다. 찾은 것은 답에만 담고 어디에도 남기지 않는다. 밖을 기다리는 동안 DB를 잡지 않게 트랜잭션을 쓰지 않는다 */
@Service
@RequiredArgsConstructor
public class LivePlaceService {

  // 가게 하나를 찾는 것을 한 번으로 센다. 목록 한 쪽이 20곳이다
  private static final int MINUTE_LIMIT = 100;
  private static final int DAILY_LIMIT = 1_000;
  // 카카오를 한꺼번에 부르는 수. 모든 학생이 함께 쓴다
  private static final int AT_ONCE = 8;
  private static final Duration DEADLINE = Duration.ofSeconds(6);

  private final KakaoLocalClient kakaoClient;
  private final ShopRepository shopRepository;
  private final ShopSearchCountRepository searchCountRepository;
  private final ExecutorService executor = Executors.newFixedThreadPool(AT_ONCE, Thread.ofPlatform().daemon().name("kakao-", 0).factory());

  @PreDestroy
  void stop() {
    executor.shutdownNow();
  }

  public LivePlacesResponse search(String query, int page, UUID memberId) {
    String key = kakaoClient.requireKey();
    count(memberId, 1);
    Page found = await(executor.submit(() -> kakaoClient.search(key, query, page)), Instant.now().plus(DEADLINE));
    return new LivePlacesResponse(found.documents().stream().map(LivePlaceResponse::of).toList(), hasNext(found, page));
  }

  /** 가게마다 저장한 검색어로 다시 찾아 장소 ID가 같은 것만 준다. 카카오가 답하지 않은 가게는 FAILED로 준다. 숨겼거나 없는 가게는 빠진다 */
  public List<LiveShopResponse> find(Set<UUID> shopIds, UUID memberId) {
    String key = kakaoClient.requireKey();
    List<PlaceKey> shops = shopRepository.findPlaceKeys(shopIds);
    if (shops.isEmpty()) {
      return List.of();
    }
    // 같은 검색어로 고른 가게들은 한 번만 찾는다
    Map<String, Set<String>> wanted = shops.stream().collect(Collectors.groupingBy(PlaceKey::query, LinkedHashMap::new, Collectors.mapping(PlaceKey::placeId, Collectors.toSet())));
    count(memberId, wanted.size());
    Instant deadline = Instant.now().plus(DEADLINE);
    Map<String, Future<Map<String, LivePlaceResponse>>> searches = new LinkedHashMap<>();
    wanted.forEach((query, placeIds) -> searches.put(query, executor.submit(() -> findAll(key, query, placeIds))));
    Map<String, Map<String, LivePlaceResponse>> found = new HashMap<>();
    searches.forEach((query, search) -> {
      try {
        found.put(query, await(search, deadline));
      } catch (CustomException e) {
        // 이 검색어의 가게만 FAILED로 준다
      }
    });
    return shops.stream().map(shop -> {
      Map<String, LivePlaceResponse> places = found.get(shop.query());
      LivePlaceResponse place = places == null ? null : places.get(shop.placeId());
      return new LiveShopResponse(shop.id(), places == null ? State.FAILED : place == null ? State.MISSING : State.FOUND, place);
    }).toList();
  }

  private Map<String, LivePlaceResponse> findAll(String key, String query, Set<String> placeIds) {
    Map<String, LivePlaceResponse> found = new HashMap<>();
    for (int page = 1; page <= KakaoLocalClient.MAX_PAGES; page++) {
      Page result = kakaoClient.search(key, query, page);
      result.documents().stream().filter(it -> placeIds.contains(it.id())).forEach(it -> found.put(it.id(), LivePlaceResponse.of(it)));
      if (found.size() == placeIds.size() || !hasNext(result, page)) {
        break;
      }
    }
    return found;
  }

  private boolean hasNext(Page found, int page) {
    return !found.meta().is_end() && page < KakaoLocalClient.MAX_PAGES;
  }

  private <T> T await(Future<T> search, Instant deadline) {
    try {
      return search.get(Math.max(0, Duration.between(Instant.now(), deadline).toMillis()), TimeUnit.MILLISECONDS);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
    } catch (TimeoutException | ExecutionException e) {
      // 카카오가 거절한 까닭은 KakaoLocalClient가 로그에 남겼다. 받은 내용이 섞이지 않게 원인을 붙이지 않는다
    }
    search.cancel(true);
    throw new CustomException(ErrorCode.SHOP_SEARCH_UNAVAILABLE);
  }

  /** 한 학생이 카카오의 하루 이용량을 다 쓰지 못하게 막는다 */
  private void count(UUID memberId, int amount) {
    SearchCount count = searchCountRepository.increase(memberId, amount, LocalDate.now(ShopDealManager.SEOUL), Instant.now().truncatedTo(ChronoUnit.MINUTES));
    if (count.dayCount() > DAILY_LIMIT) {
      throw new CustomException(ErrorCode.SHOP_SEARCH_LIMIT, "오늘 찾을 수 있는 횟수를 모두 썼어요. 내일 다시 찾아 주세요.");
    }
    if (count.minuteCount() > MINUTE_LIMIT) {
      throw new CustomException(ErrorCode.SHOP_SEARCH_LIMIT);
    }
  }
}
