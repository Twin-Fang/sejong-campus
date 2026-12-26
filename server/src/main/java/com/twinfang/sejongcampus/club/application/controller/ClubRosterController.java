package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterConfirmRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterCorrectionRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterEditRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterAskedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MyClubRosterResponse;
import com.twinfang.sejongcampus.club.application.service.ClubRosterService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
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

/** 부원 명부. id는 회원이 아니라 명부의 줄이다 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/roster")
@RequiredArgsConstructor
public class ClubRosterController {

  private final ClubRosterService clubRosterService;
  private final CsvDownload csvDownload;

  @GetMapping
  public ClubRosterResponse getRoster(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubRosterService.getRoster(clubId, memberId(jwt));
  }

  @GetMapping("/download")
  public ResponseEntity<String> download(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return csvDownload.respond(clubRosterService.download(clubId, memberId(jwt)));
  }

  /** 확인하지 않은 사람에게 하루 한 번 알린다 */
  @PostMapping("/ask")
  public ClubRosterAskedResponse ask(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubRosterService.ask(clubId, memberId(jwt));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void edit(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubRosterEditRequest request) {
    clubRosterService.edit(clubId, id, memberId(jwt), request);
  }

  /** 고친 계열과 학과를 회원 정보로 되돌린다 */
  @DeleteMapping("/{id}/edit")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reset(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubRosterService.reset(clubId, id, memberId(jwt));
  }

  /** 부원이 남긴 고칠 점을 끝낸다 */
  @DeleteMapping("/{id}/correction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resolveCorrection(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubRosterService.resolveCorrection(clubId, id, memberId(jwt));
  }

  @GetMapping("/me")
  public MyClubRosterResponse getMine(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubRosterService.getMine(clubId, memberId(jwt));
  }

  /** 확인한 뒤에 전화번호만 고칠 때도 부른다 */
  @PutMapping("/me/confirmation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void confirm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubRosterConfirmRequest request) {
    clubRosterService.confirm(clubId, memberId(jwt), request.phone());
  }

  @PutMapping("/me/correction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void requestCorrection(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubRosterCorrectionRequest request) {
    clubRosterService.requestCorrection(clubId, memberId(jwt), request.message());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
