package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubChatRoomRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubChatRoomResponse;
import com.twinfang.sejongcampus.club.application.service.ClubChatService;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import jakarta.validation.Valid;
import java.util.List;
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

/** 동아리의 채팅방 목록과 관리. 대화는 채팅 API를 쓴다 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/chat-rooms")
@RequiredArgsConstructor
public class ClubChatController {

  private final ClubChatService clubChatService;

  @GetMapping
  public List<ClubChatRoomResponse> getRooms(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubChatService.getRooms(clubId, memberId(jwt));
  }

  /** 만들고 들어간다. 돌려주는 id는 대화할 채팅방이다 */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @Valid @RequestBody ClubChatRoomRequest request) {
    return new CreatedResponse(clubChatService.create(clubId, memberId(jwt), request.name()));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void rename(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubChatRoomRequest request) {
    clubChatService.rename(clubId, id, memberId(jwt), request.name());
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubChatService.delete(clubId, id, memberId(jwt));
  }

  /** 들어간다. 돌려주는 id는 대화할 채팅방이다 */
  @PostMapping("/{id}/chat")
  public CreatedResponse enter(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return new CreatedResponse(clubChatService.enter(clubId, id, memberId(jwt)));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
