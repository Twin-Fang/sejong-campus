package com.twinfang.sejongcampus.emoticon.application.controller;

import com.twinfang.sejongcampus.emoticon.application.dto.request.EmoticonPackRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.response.MyEmoticonPackResponse;
import com.twinfang.sejongcampus.emoticon.application.service.EmoticonApplicationService;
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

/** 내가 만든 묶음 */
@RestController
@RequestMapping("/api/me/emoticon-applications")
@RequiredArgsConstructor
public class EmoticonApplicationController {

  private final EmoticonApplicationService applicationService;

  @GetMapping
  public List<MyEmoticonPackResponse> getMine(@AuthenticationPrincipal Jwt jwt) {
    return applicationService.getMine(memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public MyEmoticonPackResponse apply(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody EmoticonPackRequest request) {
    return applicationService.apply(memberId(jwt), request);
  }

  @PutMapping("/{id}")
  public MyEmoticonPackResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody EmoticonPackRequest request) {
    return applicationService.update(memberId(jwt), id, request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void takeDown(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    applicationService.takeDown(memberId(jwt), id);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
