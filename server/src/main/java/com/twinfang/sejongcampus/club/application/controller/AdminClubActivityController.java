package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventClubsRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventInvitationRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubNoticeRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPollRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubNoticeResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.AdminClubActivityService;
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

/** 관리자가 하는 동아리의 공지, 행사, 투표 */
@RestController
@RequestMapping("/api/admin/clubs/{clubId}")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CLUB_RUN)
public class AdminClubActivityController {

  private final AdminClubActivityService activityService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/notices")
  public PagedModel<ClubNoticeResponse> getNotices(@PathVariable UUID clubId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(activityService.getNotices(clubId, page, size));
  }

  @GetMapping("/notices/{id}")
  public ClubNoticeResponse getNotice(@PathVariable UUID clubId, @PathVariable UUID id) {
    return activityService.getNotice(clubId, id);
  }

  @PostMapping("/notices")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse createNotice(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody ClubNoticeRequest request) {
    return new CreatedResponse(activityService.createNotice(clubId, request, adminName(jwt)));
  }

  @PutMapping("/notices/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateNotice(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubNoticeRequest request) {
    activityService.updateNotice(clubId, id, request, adminName(jwt));
  }

  @DeleteMapping("/notices/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteNotice(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    activityService.deleteNotice(clubId, id, adminName(jwt));
  }

  @PostMapping("/notices/{id}/remind")
  public ClubRemindedResponse remindNotice(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return activityService.remindNotice(clubId, id, adminName(jwt));
  }

  @GetMapping("/events")
  public PagedModel<ClubEventResponse> getEvents(@PathVariable UUID clubId,
      @RequestParam(defaultValue = "false") boolean past, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(activityService.getEvents(clubId, past, page, size));
  }

  @GetMapping("/events/{id}")
  public ClubEventResponse getEvent(@PathVariable UUID clubId, @PathVariable UUID id) {
    return activityService.getEvent(clubId, id);
  }

  @PostMapping("/events")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse createEvent(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody ClubEventRequest request) {
    return new CreatedResponse(activityService.createEvent(clubId, request, adminName(jwt)));
  }

  @PutMapping("/events/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateEvent(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubEventRequest request) {
    activityService.updateEvent(clubId, id, request, adminName(jwt));
  }

  @DeleteMapping("/events/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteEvent(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    activityService.deleteEvent(clubId, id, adminName(jwt));
  }

  @PostMapping("/events/{id}/remind")
  public ClubRemindedResponse remindEvent(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return activityService.remindEvent(clubId, id, adminName(jwt));
  }

  @PostMapping("/events/{id}/cancel")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelEvent(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    activityService.cancelEvent(clubId, id, adminName(jwt));
  }

  @PostMapping("/events/{id}/clubs")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void inviteClubs(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubEventClubsRequest request) {
    activityService.inviteClubs(clubId, id, request.clubIds(), adminName(jwt));
  }

  @DeleteMapping("/events/{id}/clubs/{invitedClubId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeEventClub(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @PathVariable UUID invitedClubId) {
    activityService.removeEventClub(clubId, id, invitedClubId, adminName(jwt));
  }

  @PutMapping("/events/{id}/invitation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void answerInvitation(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubEventInvitationRequest request) {
    activityService.answerInvitation(clubId, id, request.accepted(), adminName(jwt));
  }

  @GetMapping("/polls")
  public PagedModel<ClubPollResponse> getPolls(@PathVariable UUID clubId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(activityService.getPolls(clubId, page, size));
  }

  @GetMapping("/polls/{id}")
  public ClubPollResponse getPoll(@PathVariable UUID clubId, @PathVariable UUID id) {
    return activityService.getPoll(clubId, id);
  }

  @PostMapping("/polls")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse createPoll(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody ClubPollRequest request) {
    return new CreatedResponse(activityService.createPoll(clubId, request, adminName(jwt)));
  }

  @PutMapping("/polls/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updatePoll(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubPollRequest request) {
    activityService.updatePoll(clubId, id, request, adminName(jwt));
  }

  @DeleteMapping("/polls/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deletePoll(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    activityService.deletePoll(clubId, id, adminName(jwt));
  }

  @PostMapping("/polls/{id}/remind")
  public ClubRemindedResponse remindPoll(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return activityService.remindPoll(clubId, id, adminName(jwt));
  }

  @PostMapping("/polls/{id}/close")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void closePoll(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    activityService.closePoll(clubId, id, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
