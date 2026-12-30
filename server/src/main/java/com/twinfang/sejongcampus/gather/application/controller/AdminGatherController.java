package com.twinfang.sejongcampus.gather.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherHiddenRequest;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherDetailResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherItemResponse;
import com.twinfang.sejongcampus.gather.application.service.AdminGatherService;
import com.twinfang.sejongcampus.gather.core.GatherType;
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
@RequestMapping("/api/admin/gatherings")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.GATHER)
public class AdminGatherController {

  private final AdminGatherService gatherService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AdminGatherItemResponse> search(@RequestParam(defaultValue = "") String query,
      @RequestParam(required = false) GatherType type,
      @RequestParam(required = false) AdminMarketState state,
      @RequestParam(defaultValue = "false") boolean reportedOnly,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(gatherService.search(query, type, state, reportedOnly, page, size));
  }

  @GetMapping("/{id}")
  public AdminGatherDetailResponse getItem(@PathVariable UUID id) {
    return gatherService.getItem(id);
  }

  @PutMapping("/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setHidden(@PathVariable UUID id, @Valid @RequestBody GatherHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    gatherService.setHidden(id, request.hidden(), adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}/closed")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void close(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    gatherService.close(id, adminAuthService.displayName(jwt.getSubject()));
  }
}
