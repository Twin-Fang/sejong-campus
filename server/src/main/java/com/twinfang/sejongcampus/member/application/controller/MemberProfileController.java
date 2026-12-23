package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.member.application.dto.response.PublicProfileResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.application.service.ProfilePhotoService;
import com.twinfang.sejongcampus.member.infrastructure.storage.ProfilePhotoStorage;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/members/{memberId}")
@RequiredArgsConstructor
public class MemberProfileController {

  private static final MediaType WEBP = MediaType.parseMediaType("image/webp");

  private final MemberService memberService;
  private final ProfilePhotoService profilePhotoService;
  private final ProfilePhotoStorage profilePhotoStorage;

  @GetMapping("/profile")
  public PublicProfileResponse getPublicProfile(@PathVariable UUID memberId) {
    return PublicProfileResponse.of(memberService.getPublishedMember(memberId), profilePhotoStorage.url(memberId));
  }

  // 비공개로 바꾸면 바로 보이지 않도록 브라우저가 매번 서버에 확인하게 한다
  @GetMapping("/photo")
  public ResponseEntity<Resource> getPhoto(@PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt)
      throws IOException {
    Resource photo = profilePhotoService.get(memberId, UUID.fromString(jwt.getSubject()));
    return ResponseEntity.ok()
        .contentType(WEBP)
        .cacheControl(CacheControl.noCache().cachePrivate())
        .lastModified(photo.lastModified())
        .body(photo);
  }
}
