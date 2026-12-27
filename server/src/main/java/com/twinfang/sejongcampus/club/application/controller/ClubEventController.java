package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventAnswerRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventClubsRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventInvitationRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubEventService;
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

/** 동아리의 행사. 초대받은 동아리의 운영진과, 수락한 동아리의 부원도 자기 동아리의 주소로 본다 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/events")
@RequiredArgsConstructor
public class ClubEventController {

  private final ClubEventService clubEventService;

  @GetMapping
  public PagedModel<ClubEventResponse> getEvents(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @RequestParam(defaultValue = "false") boolean past, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(clubEventService.getEvents(clubId, memberId(jwt), past, page, size));
  }

  @GetMapping("/{id}")
  public ClubEventResponse getEvent(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return clubEventService.getEvent(clubId, id, memberId(jwt));
  }

  @PutMapping("/{id}/answer")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void answer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubEventAnswerRequest request) {
    clubEventService.answer(clubId, id, memberId(jwt), request.attending());
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubEventRequest request) {
    return new CreatedResponse(clubEventService.create(clubId, memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubEventRequest request) {
    clubEventService.update(clubId, id, memberId(jwt), request);
  }

  @PostMapping("/{id}/cancel")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubEventService.cancel(clubId, id, memberId(jwt));
  }

  /** 취소했거나 끝난 행사만 지운다 */
  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubEventService.delete(clubId, id, memberId(jwt));
  }

  /** 우리 동아리에서 답하지 않은 사람에게 하루 한 번 다시 알린다 */
  @PostMapping("/{id}/remind")
  public ClubRemindedResponse remind(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return clubEventService.remind(clubId, id, memberId(jwt));
  }

  /** 다른 동아리를 행사에 초대한다 */
  @PostMapping("/{id}/clubs")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void invite(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubEventClubsRequest request) {
    clubEventService.invite(clubId, id, memberId(jwt), request.clubIds());
  }

  @DeleteMapping("/{id}/clubs/{invitedClubId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeClub(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @PathVariable UUID invitedClubId) {
    clubEventService.removeClub(clubId, id, invitedClubId, memberId(jwt));
  }

  /** 초대받은 동아리가 수락하거나, 거절하거나, 수락한 행사에서 빠진다 */
  @PutMapping("/{id}/invitation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void answerInvitation(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubEventInvitationRequest request) {
    clubEventService.answerInvitation(clubId, id, memberId(jwt), request.accepted());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
