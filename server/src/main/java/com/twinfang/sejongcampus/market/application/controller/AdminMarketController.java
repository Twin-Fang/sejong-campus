package com.twinfang.sejongcampus.market.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.market.application.dto.request.MarketHiddenRequest;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketDetailResponse;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketItemResponse;
import com.twinfang.sejongcampus.market.application.service.AdminMarketService;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.core.AdminMarketState;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/market/items")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.MARKET)
public class AdminMarketController {

  private final AdminMarketService marketService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AdminMarketItemResponse> search(@RequestParam(defaultValue = "") String query,
      @RequestParam(required = false) MarketType type,
      @RequestParam(required = false) AdminMarketState state,
      @RequestParam(defaultValue = "false") boolean prohibitedOnly,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(marketService.search(query, type, state, prohibitedOnly, page, size));
  }

  @GetMapping("/{id}")
  public AdminMarketDetailResponse getItem(@PathVariable UUID id) {
    return marketService.getItem(id);
  }

  @PutMapping("/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setHidden(@PathVariable UUID id, @Valid @RequestBody MarketHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    marketService.setHidden(id, request.hidden(), adminAuthService.displayName(jwt.getSubject()));
  }
}
