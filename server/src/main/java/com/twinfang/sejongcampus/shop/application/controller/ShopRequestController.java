package com.twinfang.sejongcampus.shop.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopRequestRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopRequestResponse;
import com.twinfang.sejongcampus.shop.application.service.ShopRequestService;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
import com.twinfang.sejongcampus.shop.core.ShopKind;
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
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 추천 맛집으로 등록해 달라는 요청. 커뮤니티 이용에 동의한 학생만 쓰고 본다 */
@RestController
@RequestMapping("/api/shop-requests")
@RequiredArgsConstructor
public class ShopRequestController {

  private final ShopRequestService requestService;

  /** 추천받는 중인 요청을 곧 끝나는 것부터 준다. 술집을 빼는 것과 이름으로 찾는 것은 가게 목록과 같다 */
  @GetMapping
  public PagedModel<ShopRequestResponse> getOpen(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) UUID areaId,
      @RequestParam(required = false) ShopKind kind, @RequestParam(defaultValue = "false") boolean bars,
      @RequestParam(defaultValue = "") @Size(max = 60, message = "검색어는 60자까지 쓸 수 있어요.") String query,
      @RequestParam(defaultValue = "") @Size(max = ShopController.MAX_PLACES) List<String> placeIds,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(requestService.getOpen(new ShopFilter(areaId, kind, bars, query, placeIds), memberId(jwt), page, size));
  }

  /** 7일 안에 요청했지만 등록하지 못한 내 요청 */
  @GetMapping("/ended")
  public List<ShopRequestResponse> getMyEnded(@AuthenticationPrincipal Jwt jwt) {
    return requestService.getMyEnded(memberId(jwt));
  }

  @GetMapping("/{id}")
  public ShopRequestResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return requestService.get(id, memberId(jwt));
  }

  /** 요청의 id를 준다. 그만두려면 요청하면서 쓴 한 줄 평을 지운다 */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ShopRequestRequest request) {
    return new CreatedResponse(requestService.create(memberId(jwt), request));
  }

  /** 추천한 뒤의 요청을 준다. state가 LISTED면 이 추천으로 등록했다 */
  @PostMapping("/{id}/votes")
  public ShopRequestResponse vote(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return requestService.vote(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
