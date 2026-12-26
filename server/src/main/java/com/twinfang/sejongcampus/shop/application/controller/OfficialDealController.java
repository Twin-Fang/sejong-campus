package com.twinfang.sejongcampus.shop.application.controller;

import com.twinfang.sejongcampus.shop.application.dto.request.ShopDealRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopDealsRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.application.service.ShopDealManager;
import com.twinfang.sejongcampus.shop.application.service.ShopDealService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 공식 계정의 제휴. 올리고 고치는 것은 그 단체를 맡은 학생만 한다 */
@RestController
@RequestMapping("/api/official-accounts/{accountId}/deals")
@RequiredArgsConstructor
public class OfficialDealController {

  private final ShopDealService dealService;
  private final ShopDealManager dealManager;

  @GetMapping
  public List<ShopDealResponse> getDeals(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID accountId) {
    return dealService.getByAccount(accountId, memberId(jwt));
  }

  /** 여러 매장을 한 번에 올린다 */
  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID accountId, @Valid @RequestBody ShopDealsRequest request) {
    dealManager.create(accountId, memberId(jwt), request.deals());
  }

  /** 끝난 제휴를 고치면 다시 시작한다 */
  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID accountId, @PathVariable UUID id, @Valid @RequestBody ShopDealRequest request) {
    dealManager.update(accountId, id, memberId(jwt), request);
  }

  @PostMapping("/{id}/end")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void end(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID accountId, @PathVariable UUID id) {
    dealManager.end(accountId, id, memberId(jwt));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID accountId, @PathVariable UUID id) {
    dealManager.delete(accountId, id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
