package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubIntroductionRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubTransferRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MyClubsResponse;
import com.twinfang.sejongcampus.club.application.service.ClubManagerService;
import com.twinfang.sejongcampus.club.application.service.MyClubService;
import jakarta.validation.Valid;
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
@RequestMapping("/api/me/clubs")
@RequiredArgsConstructor
public class MyClubController {

  private final MyClubService myClubService;
  private final ClubManagerService clubManagerService;

  @GetMapping
  public MyClubsResponse getMine(@AuthenticationPrincipal Jwt jwt) {
    return myClubService.getMine(memberId(jwt));
  }

  @PutMapping("/saved/{clubId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    myClubService.save(clubId, memberId(jwt));
  }

  @DeleteMapping("/saved/{clubId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unsave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    myClubService.unsave(clubId, memberId(jwt));
  }

  @PostMapping("/applications")
  @ResponseStatus(HttpStatus.CREATED)
  public void apply(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ClubApplicationRequest request) {
    myClubService.apply(memberId(jwt), request);
  }

  @GetMapping("/{clubId}")
  public ClubResponse getManaged(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return myClubService.getManaged(clubId, memberId(jwt));
  }

  @PutMapping("/{clubId}")
  public ClubResponse introduce(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubIntroductionRequest request) {
    return myClubService.introduce(clubId, memberId(jwt), request);
  }

  @PostMapping("/{clubId}/posts")
  @ResponseStatus(HttpStatus.CREATED)
  public ClubResponse createPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @Valid @RequestBody ClubPostRequest request) {
    return myClubService.createPost(clubId, memberId(jwt), request);
  }

  @PutMapping("/{clubId}/posts/{postId}")
  public ClubResponse updatePost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody ClubPostRequest request) {
    return myClubService.updatePost(clubId, postId, memberId(jwt), request);
  }

  @DeleteMapping("/{clubId}/posts/{postId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deletePost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    myClubService.deletePost(clubId, postId, memberId(jwt));
  }

  @PostMapping("/{clubId}/transfer")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void transfer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @Valid @RequestBody ClubTransferRequest request) {
    clubManagerService.transfer(clubId, memberId(jwt), request.code());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
