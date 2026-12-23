package com.twinfang.sejongcampus.recommend.application.controller;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.recommend.application.dto.response.ExternalRecommendationResponse;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse;
import com.twinfang.sejongcampus.recommend.application.dto.response.RecommendationResponse;
import com.twinfang.sejongcampus.recommend.application.service.ExternalRecommendService;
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
  private final ExternalRecommendService externalRecommendService;
  private final MyActivityService myActivityService;

  @GetMapping("/recommendations")
  public List<RecommendationResponse> getRecommendations(@AuthenticationPrincipal Jwt jwt) {
    return recommendService.getRecommendations(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/recommendations/contests")
  public List<ExternalRecommendationResponse> getContests(@AuthenticationPrincipal Jwt jwt) {
    return externalRecommendService.getRecommendations(UUID.fromString(jwt.getSubject()), Interest.CONTEST);
  }

  @GetMapping("/recommendations/activities")
  public List<ExternalRecommendationResponse> getActivities(@AuthenticationPrincipal Jwt jwt) {
    return externalRecommendService.getRecommendations(UUID.fromString(jwt.getSubject()), Interest.ACTIVITY);
  }

  @GetMapping("/activity")
  public MyActivityResponse getActivity(@AuthenticationPrincipal Jwt jwt) {
    return myActivityService.getActivity(UUID.fromString(jwt.getSubject()));
  }
}
