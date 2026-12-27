package com.twinfang.sejongcampus.friend.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.friend.application.dto.request.FriendRequest;
import com.twinfang.sejongcampus.friend.application.dto.request.FriendSearchRequest;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendCodeResponse;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendRequestsResponse;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.friend.application.service.FriendService;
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

@RestController
@RequestMapping("/api/friends")
@RequiredArgsConstructor
public class FriendController {

  private final FriendService friendService;

  @GetMapping
  public List<FriendResponse> getFriends(@AuthenticationPrincipal Jwt jwt) {
    return friendService.getFriends(memberId(jwt));
  }

  // 학번이 주소와 접속 기록에 남지 않게 본문으로 받는다
  @PostMapping("/search")
  public List<FriendResponse> search(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody FriendSearchRequest request) {
    return friendService.search(memberId(jwt), request.keyword());
  }

  @GetMapping("/requests")
  public FriendRequestsResponse getRequests(@AuthenticationPrincipal Jwt jwt) {
    return friendService.getRequests(memberId(jwt));
  }

  @PostMapping("/requests")
  public FriendResponse request(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody FriendRequest request) {
    return friendService.request(memberId(jwt), request.memberId());
  }

  @PutMapping("/requests/{otherId}/accept")
  public FriendResponse accept(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID otherId) {
    return friendService.accept(memberId(jwt), otherId);
  }

  /** 거절, 요청 취소, 친구 끊기 */
  @DeleteMapping("/{otherId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID otherId) {
    friendService.remove(memberId(jwt), otherId);
  }

  @PutMapping("/{otherId}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void block(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID otherId) {
    friendService.block(memberId(jwt), otherId);
  }

  /** 돌려주는 id는 대화할 채팅방이다 */
  @PostMapping("/{otherId}/chat")
  public CreatedResponse openChat(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID otherId) {
    return new CreatedResponse(friendService.openChat(memberId(jwt), otherId));
  }

  @PostMapping("/codes")
  @ResponseStatus(HttpStatus.CREATED)
  public FriendCodeResponse createCode(@AuthenticationPrincipal Jwt jwt) {
    return friendService.createCode(memberId(jwt));
  }

  @GetMapping("/codes/{code}")
  public FriendResponse getCodeOwner(@AuthenticationPrincipal Jwt jwt, @PathVariable String code) {
    return friendService.getCodeOwner(memberId(jwt), code);
  }

  @PostMapping("/codes/{code}")
  public FriendResponse addByCode(@AuthenticationPrincipal Jwt jwt, @PathVariable String code) {
    return friendService.addByCode(memberId(jwt), code);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
