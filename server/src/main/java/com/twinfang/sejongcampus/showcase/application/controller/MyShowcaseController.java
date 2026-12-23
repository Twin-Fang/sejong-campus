package com.twinfang.sejongcampus.showcase.application.controller;

import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseRequest;
import com.twinfang.sejongcampus.showcase.application.dto.response.MyShowcaseResponse;
import com.twinfang.sejongcampus.showcase.application.service.ShowcaseService;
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

@RestController
@RequestMapping("/api/me/showcases")
@RequiredArgsConstructor
public class MyShowcaseController {

  private final ShowcaseService showcaseService;

  @GetMapping
  public List<MyShowcaseResponse> getMine(@AuthenticationPrincipal Jwt jwt) {
    return showcaseService.getMine(memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public MyShowcaseResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ShowcaseRequest request) {
    return showcaseService.create(memberId(jwt), request);
  }

  @PutMapping("/{id}")
  public MyShowcaseResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ShowcaseRequest request) {
    return showcaseService.update(id, memberId(jwt), request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    showcaseService.delete(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
