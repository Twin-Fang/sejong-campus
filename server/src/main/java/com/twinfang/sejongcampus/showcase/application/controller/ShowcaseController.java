package com.twinfang.sejongcampus.showcase.application.controller;

import com.twinfang.sejongcampus.showcase.application.dto.response.ShowcaseListResponse;
import com.twinfang.sejongcampus.showcase.application.dto.response.ShowcaseResponse;
import com.twinfang.sejongcampus.showcase.application.service.ShowcaseService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/showcases")
@RequiredArgsConstructor
public class ShowcaseController {

  private final ShowcaseService showcaseService;

  @GetMapping
  public ShowcaseListResponse getShowcases() {
    return showcaseService.getShowcases();
  }

  @GetMapping("/{id}")
  public ShowcaseResponse getShowcase(@PathVariable UUID id) {
    return showcaseService.getShowcase(id);
  }

  @PostMapping("/ads/{adId}/impressions")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addImpression(@PathVariable UUID adId) {
    showcaseService.addImpression(adId);
  }

  @PostMapping("/ads/{adId}/clicks")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addClick(@PathVariable UUID adId) {
    showcaseService.addClick(adId);
  }
}
