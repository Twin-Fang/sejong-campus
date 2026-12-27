package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.RecruitApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.response.MyRecruitResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse;
import com.twinfang.sejongcampus.club.application.service.ClubRecruitService;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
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

/** 학생이 세종캠퍼스로 내는 동아리 지원서 */
@RestController
@RequestMapping("/api/me/clubs")
@RequiredArgsConstructor
public class ClubRecruitController {

  private final ClubRecruitService clubRecruitService;

  /** 내가 낸 지원서 */
  @GetMapping("/recruits")
  public List<MyRecruitResponse> getMine(@AuthenticationPrincipal Jwt jwt) {
    return clubRecruitService.getMine(memberId(jwt));
  }

  @GetMapping("/{clubId}/recruits/{postId}")
  public RecruitFormResponse getForm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    return clubRecruitService.getForm(clubId, postId, memberId(jwt));
  }

  @PostMapping("/{clubId}/recruits/{postId}/application")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse apply(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody RecruitApplicationRequest request) {
    return new CreatedResponse(clubRecruitService.apply(clubId, postId, memberId(jwt), request));
  }

  @PutMapping("/{clubId}/recruits/{postId}/application")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void edit(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody RecruitApplicationRequest request) {
    clubRecruitService.edit(clubId, postId, memberId(jwt), request);
  }

  @DeleteMapping("/{clubId}/recruits/{postId}/application")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    clubRecruitService.cancel(clubId, postId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
