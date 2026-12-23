package com.twinfang.sejongcampus.crawl.application.dto.response;

import java.time.Instant;

// 끝난 수집이 없으면 null이다
public record CrawlRunResponse(Instant finishedAt) {
}
