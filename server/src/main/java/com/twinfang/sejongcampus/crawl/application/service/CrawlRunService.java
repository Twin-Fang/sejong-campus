package com.twinfang.sejongcampus.crawl.application.service;

import com.twinfang.sejongcampus.crawl.application.dto.response.CrawlRunResponse;
import com.twinfang.sejongcampus.crawl.infrastructure.repository.CrawlRunRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class CrawlRunService {

  private final CrawlRunRepository crawlRunRepository;

  public CrawlRunResponse getLatest() {
    return new CrawlRunResponse(crawlRunRepository.findLatestFinishedAt());
  }

  public void recordFinished() {
    crawlRunRepository.insert();
  }
}
