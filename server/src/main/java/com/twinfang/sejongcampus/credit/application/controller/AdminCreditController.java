package com.twinfang.sejongcampus.credit.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.credit.application.dto.request.CreditAdjustRequest;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditMemberResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditResponse;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/credits/members")
@RequiredArgsConstructor
public class AdminCreditController {

  private final CreditService creditService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<CreditMemberResponse> searchMembers(@RequestParam @NotBlank String query) {
    return creditService.searchMembers(query.strip());
  }

  @GetMapping("/{memberId}")
  public CreditResponse getCredit(@PathVariable UUID memberId, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return creditService.getMemberCredit(memberId, page);
  }

  @PostMapping("/{memberId}/adjustments")
  public CreditResponse adjust(@PathVariable UUID memberId, @Valid @RequestBody CreditAdjustRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return creditService.adjust(memberId, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
