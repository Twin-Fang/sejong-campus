package com.twinfang.sejongcampus.credit.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.credit.application.dto.request.CreditAdjustRequest;
import com.twinfang.sejongcampus.credit.application.dto.request.CreditGrantRequest;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditMemberResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditStatsResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditSummaryResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.MemberCreditHistoryResponse;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.format.annotation.DateTimeFormat.ISO;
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

@RestController
@RequestMapping("/api/admin/credits")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CREDIT_VIEW)
public class AdminCreditController {

  private final CreditService creditService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/summary")
  public CreditSummaryResponse getSummary() {
    return creditService.getSummary();
  }

  @GetMapping("/stats")
  public CreditStatsResponse getStats(@RequestParam @DateTimeFormat(iso = ISO.DATE) LocalDate from,
      @RequestParam @DateTimeFormat(iso = ISO.DATE) LocalDate to) {
    return creditService.getStats(from, to);
  }

  @PostMapping("/grants")
  @AdminAccess(AdminPermission.CREDIT_ADJUST)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void grantToAll(@Valid @RequestBody CreditGrantRequest request, @AuthenticationPrincipal Jwt jwt) {
    creditService.grantToAll(request, adminAuthService.displayName(jwt.getSubject()));
  }

  @GetMapping("/histories")
  public PagedModel<MemberCreditHistoryResponse> searchHistories(@RequestParam(defaultValue = "") String query,
      @RequestParam(required = false) CreditHistoryType type, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return creditService.searchHistories(query.strip(), type, page);
  }

  @GetMapping("/members")
  public List<CreditMemberResponse> searchMembers(@RequestParam @NotBlank String query) {
    return creditService.searchMembers(query.strip());
  }

  @GetMapping("/members/{memberId}")
  public CreditResponse getCredit(@PathVariable UUID memberId, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return creditService.getMemberCredit(memberId, page);
  }

  @PostMapping("/members/{memberId}/adjustments")
  @AdminAccess(AdminPermission.CREDIT_ADJUST)
  public CreditResponse adjust(@PathVariable UUID memberId, @Valid @RequestBody CreditAdjustRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return creditService.adjust(memberId, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
