package com.twinfang.sejongcampus.meet.application.controller;

import com.twinfang.sejongcampus.chat.application.service.ChatActivity;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.meet.application.dto.request.MeetConfirmRequest;
import com.twinfang.sejongcampus.meet.application.dto.request.MeetInviteRequest;
import com.twinfang.sejongcampus.meet.application.dto.request.MeetRequest;
import com.twinfang.sejongcampus.meet.application.dto.request.MeetSlotsRequest;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetCandidatesResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetInvitationResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetsResponse;
import com.twinfang.sejongcampus.meet.application.service.MeetService;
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

/** 되는 시간을 모아 약속 시간을 정하는 방 */
@RestController
@RequestMapping("/api/meets")
@RequiredArgsConstructor
public class MeetController {

  private final MeetService meetService;
  private final ChatActivity chatActivity;

  @GetMapping
  public MeetsResponse getMeets(@AuthenticationPrincipal Jwt jwt) {
    return meetService.getMeets(memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody MeetRequest request) {
    chatActivity.requireNotFlooding(memberId(jwt));
    return new CreatedResponse(meetService.create(memberId(jwt), request));
  }

  @GetMapping("/{id}")
  public MeetResponse getMeet(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return meetService.getMeet(memberId(jwt), id);
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody MeetRequest request) {
    meetService.update(memberId(jwt), id, request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    meetService.delete(memberId(jwt), id);
  }

  /** 내가 되는 시간을 통째로 바꾼다 */
  @PutMapping("/{id}/slots")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void saveSlots(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody MeetSlotsRequest request) {
    meetService.saveSlots(memberId(jwt), id, request.slots());
  }

  @PutMapping("/{id}/confirmation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void confirm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody MeetConfirmRequest request) {
    meetService.confirm(memberId(jwt), id, request);
  }

  /** 다시 정하기. 참여한 사람이 시간을 다시 고칠 수 있게 된다 */
  @DeleteMapping("/{id}/confirmation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelConfirmation(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    meetService.cancelConfirmation(memberId(jwt), id);
  }

  @GetMapping("/{id}/candidates")
  public MeetCandidatesResponse getCandidates(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return meetService.getCandidates(memberId(jwt), id);
  }

  @PostMapping("/{id}/members")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void invite(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody MeetInviteRequest request) {
    chatActivity.requireNotFlooding(memberId(jwt));
    meetService.invite(memberId(jwt), id, request.memberIds());
  }

  @DeleteMapping("/{id}/members/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    meetService.leave(memberId(jwt), id);
  }

  @GetMapping("/invitations/{code}")
  public MeetInvitationResponse getInvitation(@AuthenticationPrincipal Jwt jwt, @PathVariable String code) {
    return meetService.getInvitation(memberId(jwt), code);
  }

  /** 링크로 들어간다. 돌려주는 id는 방의 id다 */
  @PostMapping("/invitations/{code}")
  public CreatedResponse join(@AuthenticationPrincipal Jwt jwt, @PathVariable String code) {
    return new CreatedResponse(meetService.join(memberId(jwt), code));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
