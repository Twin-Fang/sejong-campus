package com.twinfang.sejongcampus.shop.application.controller;

import com.twinfang.sejongcampus.shop.application.dto.request.ShopReportRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopAreaResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDetailResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.application.service.ShopDealService;
import com.twinfang.sejongcampus.shop.application.service.ShopService;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
import com.twinfang.sejongcampus.shop.core.ShopKind;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopMark;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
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
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 학교 주변의 가게와 제휴. 커뮤니티 이용에 동의하지 않아도 볼 수 있다 */
@RestController
@RequestMapping("/api/shops")
@RequiredArgsConstructor
public class ShopController {

  private final ShopService shopService;
  private final ShopDealService dealService;

  @GetMapping("/areas")
  public List<ShopAreaResponse> getAreas() {
    return shopService.getAreas();
  }

  /** 지금 하는 제휴와 끝난 제휴를 모두 준다. 술집과 학교 주변 매장이 아닌 제휴도 들어 있어 화면이 나눈다 */
  @GetMapping("/deals")
  public List<ShopDealResponse> getDeals(@AuthenticationPrincipal Jwt jwt) {
    return dealService.getAll(memberId(jwt));
  }

  /** kind를 고르지 않으면 술집을 빼고 준다. bars가 참이면 함께 준다 */
  @GetMapping
  public PagedModel<ShopResponse> search(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "") String query,
      @RequestParam(required = false) UUID areaId, @RequestParam(required = false) ShopKind kind,
      @RequestParam(defaultValue = "false") boolean bars, @RequestParam(defaultValue = "false") boolean dealOnly,
      @RequestParam(defaultValue = "false") boolean openNow, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(shopService.search(new ShopFilter(query, areaId, kind, bars, dealOnly, openNow, false), memberId(jwt), page, size));
  }

  /** 지도에 보일 가게. bounds는 지도에 보이는 남, 서, 북, 동이고 cell은 핀 하나가 차지하는 칸의 한 변(미터)이다. 칸마다 하나만 준다 */
  @GetMapping("/pins")
  public List<ShopResponse> getPins(@AuthenticationPrincipal Jwt jwt, @RequestParam double[] bounds, @RequestParam @Min(1) int cell,
      @RequestParam(defaultValue = "") String query, @RequestParam(required = false) UUID areaId, @RequestParam(required = false) ShopKind kind,
      @RequestParam(defaultValue = "false") boolean bars, @RequestParam(defaultValue = "false") boolean dealOnly,
      @RequestParam(defaultValue = "false") boolean openNow) {
    return shopService.getPins(new ShopFilter(query, areaId, kind, bars, dealOnly, openNow, false), bounds, cell, memberId(jwt));
  }

  @GetMapping("/saved")
  public PagedModel<ShopResponse> getSaved(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(shopService.search(new ShopFilter("", null, null, true, false, false, true), memberId(jwt), page, size));
  }

  @GetMapping("/{id}")
  public ShopDetailResponse getShop(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return shopService.getShop(id, memberId(jwt));
  }

  @PutMapping("/{id}/again")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void again(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    shopService.mark(ShopMark.AGAIN, id, memberId(jwt));
  }

  @DeleteMapping("/{id}/again")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelAgain(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    shopService.unmark(ShopMark.AGAIN, id, memberId(jwt));
  }

  @PutMapping("/{id}/save")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    shopService.mark(ShopMark.SAVE, id, memberId(jwt));
  }

  @DeleteMapping("/{id}/save")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unsave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    shopService.unmark(ShopMark.SAVE, id, memberId(jwt));
  }

  @PutMapping("/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ShopReportRequest request) {
    shopService.report(id, memberId(jwt), request);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
