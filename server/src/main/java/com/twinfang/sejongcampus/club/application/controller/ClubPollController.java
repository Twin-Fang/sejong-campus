package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubPollAnswerRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPollRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubPollService;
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

/** 동아리의 부원과 운영진만 보는 투표 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/polls")
@RequiredArgsConstructor
public class ClubPollController {

  private final ClubPollService clubPollService;

  @GetMapping
  public PagedModel<ClubPollResponse> getPolls(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(clubPollService.getPolls(clubId, memberId(jwt), page, size));
  }

  @GetMapping("/{id}")
  public ClubPollResponse getPoll(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return clubPollService.getPoll(clubId, id, memberId(jwt));
  }

  @PutMapping("/{id}/answer")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void answer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubPollAnswerRequest request) {
    clubPollService.answer(clubId, id, memberId(jwt), request.optionIds());
  }

  @DeleteMapping("/{id}/answer")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelAnswer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubPollService.cancelAnswer(clubId, id, memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubPollRequest request) {
    return new CreatedResponse(clubPollService.create(clubId, memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubPollRequest request) {
    clubPollService.update(clubId, id, memberId(jwt), request);
  }

  @PostMapping("/{id}/close")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void close(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubPollService.close(clubId, id, memberId(jwt));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubPollService.delete(clubId, id, memberId(jwt));
  }

  /** 답하지 않은 사람에게 하루 한 번 다시 알린다 */
  @PostMapping("/{id}/remind")
  public ClubRemindedResponse remind(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return clubPollService.remind(clubId, id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
