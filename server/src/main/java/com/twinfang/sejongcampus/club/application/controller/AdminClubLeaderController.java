package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.chat.application.dto.request.ChatReadRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubAudienceRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubGuideRequest;
import com.twinfang.sejongcampus.chat.application.dto.request.OfficialMessageRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubLeaderRoomRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubGuideResponse;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubLeaderRoomResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubAudienceResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubGuideService;
import com.twinfang.sejongcampus.club.application.service.ClubLeaderRoomService;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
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

/** 관리자가 동아리 회장단에게 안내를 보내고 채팅방을 연다 */
@RestController
@RequestMapping("/api/admin/club-leaders")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CLUB_LEADER)
public class AdminClubLeaderController {

  private final ClubGuideService guideService;
  private final ClubLeaderRoomService roomService;
  private final AdminAuthService adminAuthService;

  /** 보내거나 열기 전에 몇 곳, 몇 명인지 센다 */
  @PostMapping("/audience")
  public ClubAudienceResponse count(@Valid @RequestBody ClubAudienceRequest request) {
    return guideService.count(request);
  }

  @GetMapping("/guides")
  public PagedModel<AdminClubGuideResponse> getGuides(@RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(guideService.getSent(page, size));
  }

  @GetMapping("/guides/{id}")
  public AdminClubGuideResponse getGuide(@PathVariable UUID id) {
    return guideService.getSent(id);
  }

  @PostMapping("/guides")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse sendGuide(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ClubGuideRequest request) {
    return new CreatedResponse(guideService.send(request, adminName(jwt)));
  }

  /** 읽지 않은 회장단에게 하루 한 번 다시 알린다 */
  @PostMapping("/guides/{id}/remind")
  public ClubRemindedResponse remindGuide(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return guideService.remind(id, adminName(jwt));
  }

  @DeleteMapping("/guides/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteGuide(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    guideService.delete(id, adminName(jwt));
  }

  @GetMapping("/rooms")
  public List<AdminClubLeaderRoomResponse> getRooms() {
    return roomService.getRooms();
  }

  @GetMapping("/rooms/{id}")
  public AdminClubLeaderRoomResponse getRoom(@PathVariable UUID id) {
    return roomService.getRoom(id);
  }

  @PostMapping("/rooms")
  @ResponseStatus(HttpStatus.CREATED)
  public AdminClubLeaderRoomResponse createRoom(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ClubLeaderRoomRequest request) {
    return roomService.create(request, adminName(jwt));
  }

  /** 대화에는 세종캠퍼스 이름으로 보인다 */
  @PostMapping("/rooms/{id}/messages")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void send(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody OfficialMessageRequest request) {
    roomService.send(id, request, adminName(jwt));
  }

  /** 관리자 가운데 한 명이 읽으면 모두 읽은 것이 된다 */
  @PutMapping("/rooms/{id}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void read(@PathVariable UUID id, @Valid @RequestBody ChatReadRequest request) {
    roomService.read(id, request.seq());
  }

  @PostMapping("/rooms/{id}/close")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void close(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    roomService.close(id, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
