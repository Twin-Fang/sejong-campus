package com.twinfang.sejongcampus.recommend.application.controller;

import com.twinfang.sejongcampus.recommend.application.dto.response.ContestRecommendationResponse;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse;
import com.twinfang.sejongcampus.recommend.application.dto.response.RecommendationResponse;
import com.twinfang.sejongcampus.recommend.application.service.ContestRecommendService;
import com.twinfang.sejongcampus.recommend.application.service.MyActivityService;
import com.twinfang.sejongcampus.recommend.application.service.RecommendService;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class RecommendController {

  private final RecommendService recommendService;
  private final ContestRecommendService contestRecommendService;
  private final MyActivityService myActivityService;

  @GetMapping("/recommendations")
  public List<RecommendationResponse> getRecommendations(@AuthenticationPrincipal Jwt jwt) {
    return recommendService.getRecommendations(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/recommendations/contests")
  public List<ContestRecommendationResponse> getContests(@AuthenticationPrincipal Jwt jwt) {
    return contestRecommendService.getContests(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/activity")
  public MyActivityResponse getActivity(@AuthenticationPrincipal Jwt jwt) {
    return myActivityService.getActivity(UUID.fromString(jwt.getSubject()));
  }
}
