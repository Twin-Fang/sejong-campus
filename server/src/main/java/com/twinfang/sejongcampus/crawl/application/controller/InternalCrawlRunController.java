package com.twinfang.sejongcampus.crawl.application.controller;

import com.twinfang.sejongcampus.crawl.application.dto.response.CrawlRunResponse;
import com.twinfang.sejongcampus.crawl.application.service.CrawlRunService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/internal/crawl-runs")
@RequiredArgsConstructor
public class InternalCrawlRunController {

  private final CrawlRunService crawlRunService;

  @GetMapping("/latest")
  public CrawlRunResponse getLatest() {
    return crawlRunService.getLatest();
  }

  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void recordFinished() {
    crawlRunService.recordFinished();
  }
}
