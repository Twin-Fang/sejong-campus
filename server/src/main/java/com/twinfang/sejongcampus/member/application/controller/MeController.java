package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.appadmin.application.service.AppAdminService;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.member.application.dto.request.AddInterestRequest;
import com.twinfang.sejongcampus.member.application.dto.request.AvatarRequest;
import com.twinfang.sejongcampus.member.application.dto.request.PhotoRequest;
import com.twinfang.sejongcampus.member.application.dto.request.ProfileRequest;
import com.twinfang.sejongcampus.member.application.dto.request.SearchableRequest;
import com.twinfang.sejongcampus.member.application.dto.response.MemberResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.HomeLayout;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class MeController {

  private final MemberService memberService;
  private final SessionCookie sessionCookie;
  private final CreditService creditService;
  private final AppAdminService appAdminService;
  private final AcademicService academicService;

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

  @PutMapping("/avatar")
  public MemberResponse updateAvatar(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody AvatarRequest request) {
    return toResponse(memberService.updateAvatar(memberId(jwt), request.avatar()), jwt);
  }

  @PutMapping("/photo")
  public MemberResponse updatePhoto(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody PhotoRequest request) {
    return toResponse(memberService.updatePhoto(memberId(jwt), request.photoId()), jwt);
  }

  @DeleteMapping("/photo")
  public MemberResponse deletePhoto(@AuthenticationPrincipal Jwt jwt) {
    return toResponse(memberService.updatePhoto(memberId(jwt), null), jwt);
  }

  @PutMapping("/home-layout")
  public MemberResponse updateHomeLayout(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody HomeLayout request) {
    return toResponse(memberService.updateHomeLayout(memberId(jwt), request), jwt);
  }

  @PutMapping("/searchable")
  public MemberResponse updateSearchable(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody SearchableRequest request) {
    return toResponse(memberService.updateSearchable(memberId(jwt), request.searchable()), jwt);
  }

  @PostMapping("/interests")
  public MemberResponse addInterest(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody AddInterestRequest request) {
    return toResponse(memberService.addInterest(memberId(jwt), request.code()), jwt);
  }

  @DeleteMapping("/interests/{code}")
  public MemberResponse removeInterest(@AuthenticationPrincipal Jwt jwt, @PathVariable Interest code) {
    return toResponse(memberService.removeInterest(memberId(jwt), code), jwt);
  }

  @DeleteMapping
  public ResponseEntity<Void> withdraw(@AuthenticationPrincipal Jwt jwt) {
    memberService.withdraw(memberId(jwt));
    return ResponseEntity.noContent().header(HttpHeaders.SET_COOKIE, sessionCookie.expire()).build();
  }

  private MemberResponse toResponse(Member member, Jwt jwt) {
    return MemberResponse.of(member, jwt.getExpiresAt(), creditService.visit(member), appAdminService.isAdmin(member.getId()),
        academicService.getStanding(member.getId()).lastTermGrade());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
