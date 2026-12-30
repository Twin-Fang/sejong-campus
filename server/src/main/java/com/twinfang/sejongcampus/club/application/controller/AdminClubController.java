package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationStatusRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubBasicsRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubMembersRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPostHiddenRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubMemberAddedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MemberClubsResponse;
import com.twinfang.sejongcampus.club.application.service.AdminClubService;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PendingApplication;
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
@RequestMapping("/api/admin/clubs")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CLUB)
public class AdminClubController {

  private final AdminClubService adminClubService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/{id}")
  @AdminAccess({AdminPermission.CLUB, AdminPermission.CLUB_RUN})
  public AdminClubResponse getClub(@PathVariable UUID id) {
    return adminClubService.getClub(id);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public AdminClubResponse create(@Valid @RequestBody ClubBasicsRequest request, @AuthenticationPrincipal Jwt jwt) {
    return adminClubService.create(request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}")
  public AdminClubResponse update(@PathVariable UUID id, @Valid @RequestBody ClubBasicsRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminClubService.update(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @DeleteMapping("/{id}/managers/{memberId}")
  @AdminAccess(AdminPermission.CLUB_RUN)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeManager(@PathVariable UUID id, @PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt) {
    adminClubService.removeManager(id, memberId, adminAuthService.displayName(jwt.getSubject()));
  }

  @PostMapping("/{id}/members")
  @AdminAccess(AdminPermission.CLUB_RUN)
  public ClubMemberAddedResponse addMembers(@PathVariable UUID id, @Valid @RequestBody ClubMembersRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminClubService.addMembers(id, request.studentIds(), adminAuthService.displayName(jwt.getSubject()));
  }

  @DeleteMapping("/{id}/members/{memberId}")
  @AdminAccess(AdminPermission.CLUB_RUN)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeMember(@PathVariable UUID id, @PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt) {
    adminClubService.removeMember(id, memberId, adminAuthService.displayName(jwt.getSubject()));
  }

  /** 한 학생의 소속 동아리 */
  @GetMapping("/members/{memberId}")
  @AdminAccess(AdminPermission.CLUB_RUN)
  public MemberClubsResponse getClubsOf(@PathVariable UUID memberId) {
    return adminClubService.getClubsOf(memberId);
  }

  @GetMapping("/applications")
  public List<PendingApplication> getPending() {
    return adminClubService.getPending();
  }

  @PutMapping("/applications/{applicationId}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handle(@PathVariable UUID applicationId, @Valid @RequestBody ClubApplicationStatusRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    adminClubService.handle(applicationId, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/posts/{postId}/hidden")
  @AdminAccess(AdminPermission.CLUB_RUN)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeHidden(@PathVariable UUID postId, @RequestBody ClubPostHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminClubService.changeHidden(postId, request.hidden(), adminAuthService.displayName(jwt.getSubject()));
  }
}
