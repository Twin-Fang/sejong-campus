package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubNoticeRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubNoticeResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubNoticeService;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 동아리의 부원과 운영진만 보는 공지 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/notices")
@RequiredArgsConstructor
public class ClubNoticeController {

  private final ClubNoticeService clubNoticeService;

  @GetMapping
  public PagedModel<ClubNoticeResponse> getNotices(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(clubNoticeService.getNotices(clubId, memberId(jwt), page, size));
  }

  /** 열면 읽은 것으로 남긴다 */
  @GetMapping("/{id}")
  public ClubNoticeResponse getNotice(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return clubNoticeService.getNotice(clubId, id, memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubNoticeRequest request) {
    return new CreatedResponse(clubNoticeService.create(clubId, memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubNoticeRequest request) {
    clubNoticeService.update(clubId, id, memberId(jwt), request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubNoticeService.delete(clubId, id, memberId(jwt));
  }

  /** 읽지 않은 사람에게 하루 한 번 다시 알린다 */
  @PostMapping("/{id}/remind")
  public ClubRemindedResponse remind(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return clubNoticeService.remind(clubId, id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
