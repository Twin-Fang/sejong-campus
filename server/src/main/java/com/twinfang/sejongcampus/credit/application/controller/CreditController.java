package com.twinfang.sejongcampus.credit.application.controller;

import com.twinfang.sejongcampus.credit.application.dto.response.CreditResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditRewardResponse;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/credit")
@RequiredArgsConstructor
public class CreditController {

  private final CreditService creditService;

  @GetMapping("/rewards")
  public CreditRewardResponse getRewards() {
    return creditService.getRewards();
  }

  @GetMapping
  public CreditResponse getCredit(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return creditService.getCredit(UUID.fromString(jwt.getSubject()), page);
  }
}
