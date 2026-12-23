package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.member.application.dto.request.AddInterestRequest;
import com.twinfang.sejongcampus.member.application.dto.request.ProfileRequest;
import com.twinfang.sejongcampus.member.application.dto.response.MemberResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.application.service.ProfilePhotoService;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.storage.ProfilePhotoStorage;
import com.twinfang.sejongcampus.search.application.service.QuestionLimiter;
import jakarta.validation.Valid;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class MeController {

  private final MemberService memberService;
  private final SessionCookie sessionCookie;
  private final QuestionLimiter questionLimiter;
  private final ProfilePhotoService profilePhotoService;
  private final ProfilePhotoStorage profilePhotoStorage;

  @GetMapping
  public MemberResponse getMe(@AuthenticationPrincipal Jwt jwt) {
    return toResponse(memberService.getMember(memberId(jwt)), jwt);
  }

  @PatchMapping("/profile")
  public MemberResponse updateProfile(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ProfileRequest request) {
    return toResponse(memberService.updateProfile(memberId(jwt), request), jwt);
  }

  @PutMapping("/introduction")
  public MemberResponse updateIntroduction(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody Introduction request) {
    return toResponse(memberService.updateIntroduction(memberId(jwt), request), jwt);
  }

  @PutMapping("/photo")
  public MemberResponse updatePhoto(@AuthenticationPrincipal Jwt jwt, @RequestParam MultipartFile photo) throws IOException {
    profilePhotoService.update(memberId(jwt), photo.getBytes());
    return getMe(jwt);
  }

  @DeleteMapping("/photo")
  public MemberResponse deletePhoto(@AuthenticationPrincipal Jwt jwt) {
    profilePhotoService.delete(memberId(jwt));
    return getMe(jwt);
  }

  @PostMapping("/interests")
  public MemberResponse addInterest(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody AddInterestRequest request) {
    return toResponse(memberService.addInterest(memberId(jwt), request.code()), jwt);
  }

  @DeleteMapping
  public ResponseEntity<Void> withdraw(@AuthenticationPrincipal Jwt jwt) {
    memberService.withdraw(memberId(jwt));
    return ResponseEntity.noContent().header(HttpHeaders.SET_COOKIE, sessionCookie.expire()).build();
  }

  private MemberResponse toResponse(Member member, Jwt jwt) {
    return MemberResponse.of(member, jwt.getExpiresAt(), questionLimiter.remaining(member.getId()),
        profilePhotoStorage.url(member.getId()));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
