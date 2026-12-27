package com.twinfang.sejongcampus.groupchat.application.controller;

import com.twinfang.sejongcampus.chat.application.service.ChatActivity;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.request.TeamChatRequest;
import com.twinfang.sejongcampus.groupchat.application.dto.request.TeamInviteRequest;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamInvitationResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamInviteLinkResponse;
import com.twinfang.sejongcampus.groupchat.application.service.TeamChatService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 팀 채팅방 만들기와 초대. roomId는 채팅 API와 같은 채팅방의 id이고, 대화와 나가기는 채팅 API를 쓴다 */
@RestController
@RequestMapping("/api/team-chats")
@RequiredArgsConstructor
public class TeamChatController {

  private final TeamChatService teamChatService;
  private final ChatActivity chatActivity;

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody TeamChatRequest request) {
    chatActivity.requireNotFlooding(memberId(jwt));
    return new CreatedResponse(teamChatService.create(memberId(jwt), request.name(), request.memberIds()));
  }

  /** 부를 수 있는 학생. 만들기 전이면 roomId 없이 부른다 */
  @GetMapping("/candidates")
  public TeamCandidatesResponse getCandidates(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) UUID roomId) {
    return teamChatService.getCandidates(memberId(jwt), roomId);
  }

  @PostMapping("/{roomId}/members")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void invite(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @Valid @RequestBody TeamInviteRequest request) {
    chatActivity.requireNotFlooding(memberId(jwt));
    teamChatService.invite(memberId(jwt), roomId, request.memberIds());
  }

  @GetMapping("/{roomId}/invite-link")
  public TeamInviteLinkResponse getInviteLink(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    return teamChatService.getInviteLink(memberId(jwt), roomId);
  }

  /** 새 링크로 바꾼다. 방장만 한다 */
  @PostMapping("/{roomId}/invite-link")
  public TeamInviteLinkResponse renewInviteLink(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    return teamChatService.renewInviteLink(memberId(jwt), roomId);
  }

  @GetMapping("/invitations/{code}")
  public TeamInvitationResponse getInvitation(@AuthenticationPrincipal Jwt jwt, @PathVariable String code) {
    return teamChatService.getInvitation(memberId(jwt), code);
  }

  /** 링크로 들어간다. 돌려주는 id는 대화할 채팅방이다 */
  @PostMapping("/invitations/{code}")
  public CreatedResponse join(@AuthenticationPrincipal Jwt jwt, @PathVariable String code) {
    return new CreatedResponse(teamChatService.join(memberId(jwt), code));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
