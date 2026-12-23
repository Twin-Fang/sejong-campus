package com.twinfang.sejongcampus.search.application.controller;

import com.twinfang.sejongcampus.search.application.dto.request.AnswerReportRequest;
import com.twinfang.sejongcampus.search.application.dto.request.SearchRequest;
import com.twinfang.sejongcampus.search.application.dto.response.QuestionHistoryResponse;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import com.twinfang.sejongcampus.search.application.service.AnswerReportService;
import com.twinfang.sejongcampus.search.application.service.SearchService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/search")
@RequiredArgsConstructor
public class SearchController {

  private final SearchService searchService;
  private final AnswerReportService answerReportService;

  // 질문이 주소나 접속 기록에 남지 않게 본문으로 받는다
  @PostMapping
  public SearchResponse search(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody SearchRequest request) {
    return searchService.search(UUID.fromString(jwt.getSubject()), request.question());
  }

  @GetMapping("/history")
  public List<QuestionHistoryResponse> getHistory(@AuthenticationPrincipal Jwt jwt) {
    return searchService.getHistory(UUID.fromString(jwt.getSubject()));
  }

  // 내가 받은 답변만 신고할 수 있고, 여러 번 신고해도 한 건이다
  @PostMapping("/history/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody AnswerReportRequest request) {
    answerReportService.report(UUID.fromString(jwt.getSubject()), id, request.reason());
  }
}
