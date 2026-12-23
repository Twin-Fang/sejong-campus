package com.twinfang.sejongcampus.search.application.controller;

import com.twinfang.sejongcampus.search.application.dto.request.SearchRequest;
import com.twinfang.sejongcampus.search.application.dto.response.QuestionHistoryResponse;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import com.twinfang.sejongcampus.search.application.service.SearchService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/search")
@RequiredArgsConstructor
public class SearchController {

  private final SearchService searchService;

  // 질문이 주소나 접속 기록에 남지 않게 본문으로 받는다
  @PostMapping
  public SearchResponse search(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody SearchRequest request) {
    return searchService.search(UUID.fromString(jwt.getSubject()), request.question());
  }

  @GetMapping("/history")
  public List<QuestionHistoryResponse> getHistory(@AuthenticationPrincipal Jwt jwt) {
    return searchService.getHistory(UUID.fromString(jwt.getSubject()));
  }
}
