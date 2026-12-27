package com.twinfang.sejongcampus.market.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.market.application.dto.request.MarketItemRequest;
import com.twinfang.sejongcampus.market.application.dto.request.SaleStatusRequest;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemResponse;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemSummaryResponse;
import com.twinfang.sejongcampus.market.application.service.MarketService;
import com.twinfang.sejongcampus.market.core.ItemCategory;
import com.twinfang.sejongcampus.market.core.MarketType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/market/items")
@RequiredArgsConstructor
public class MarketController {

  private final MarketService marketService;

  @GetMapping
  public PagedModel<MarketItemSummaryResponse> getItems(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) List<MarketType> type,
      @RequestParam(required = false) ItemCategory category,
      @RequestParam(required = false) @Size(max = 100) String query,
      @RequestParam(defaultValue = "true") boolean onSaleOnly,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(marketService.getItems(type, category, query, onSaleOnly, memberId(jwt), page, size));
  }

  // 글자로는 맞지 않지만 뜻이 비슷한 글을 가까운 순서로 준다. 입력을 멈춘 뒤에 부른다
  @GetMapping("/similar")
  public List<MarketItemSummaryResponse> getSimilar(@AuthenticationPrincipal Jwt jwt,
      @RequestParam List<MarketType> type,
      @RequestParam(required = false) ItemCategory category,
      @RequestParam @Size(max = 100) String query,
      @RequestParam(defaultValue = "true") boolean onSaleOnly) {
    return marketService.getSimilar(type, category, query, onSaleOnly, memberId(jwt));
  }

  @GetMapping("/mine")
  public PagedModel<MarketItemSummaryResponse> getMine(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(marketService.getMine(memberId(jwt), page, size));
  }

  @GetMapping("/joined")
  public PagedModel<MarketItemSummaryResponse> getJoined(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(marketService.getJoined(memberId(jwt), page, size));
  }

  /** 관심을 누른 글. 누르고 취소하는 것은 커뮤니티 글의 좋아요(/api/community/posts/{id}/like)를 함께 쓴다 */
  @GetMapping("/liked")
  public PagedModel<MarketItemSummaryResponse> getLiked(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(marketService.getLiked(memberId(jwt), page, size));
  }

  @GetMapping("/{id}")
  public MarketItemResponse getItem(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return marketService.getItem(id, memberId(jwt));
  }

  // 이 글과 비슷한 글을 최대 6개 준다. 위의 /similar는 검색어로 찾은 결과다
  @GetMapping("/{id}/similar")
  public List<MarketItemSummaryResponse> getSimilarTo(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return marketService.getSimilarTo(id, memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody MarketItemRequest request) {
    return new CreatedResponse(marketService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody MarketItemRequest request) {
    marketService.update(id, memberId(jwt), request);
  }

  @PutMapping("/{id}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateStatus(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody SaleStatusRequest request) {
    marketService.updateStatus(id, memberId(jwt), request.status());
  }

  @PutMapping("/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void join(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    marketService.join(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    marketService.leave(id, memberId(jwt));
  }

  @PutMapping("/{id}/participants/{participantId}/selection")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void select(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID participantId) {
    marketService.select(id, participantId, memberId(jwt));
  }

  /** 이 글로 대화할 방을 열거나 찾는다. 중고거래는 판매자와, 심부름은 맡은 학생과의 1:1 방이고 나머지는 단체방이다 */
  @PostMapping("/{id}/chat")
  public CreatedResponse openChat(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return new CreatedResponse(marketService.openChat(id, memberId(jwt)));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    marketService.delete(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
