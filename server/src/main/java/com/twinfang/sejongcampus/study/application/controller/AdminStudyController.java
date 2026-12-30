package com.twinfang.sejongcampus.study.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.study.application.dto.request.StudyReasonRequest;
import com.twinfang.sejongcampus.study.application.dto.response.AdminStudyMemberResponse;
import com.twinfang.sejongcampus.study.application.dto.response.AdminStudySessionResponse;
import com.twinfang.sejongcampus.study.application.service.AdminStudyService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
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

@RestController
@RequestMapping("/api/admin/study")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.STUDY)
public class AdminStudyController {

  private final AdminStudyService adminStudyService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/members")
  public PagedModel<AdminStudyMemberResponse> getMembers(@RequestParam(defaultValue = "") String query,
      @RequestParam(defaultValue = "false") boolean excluded, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(adminStudyService.getMembers(query.strip(), excluded, page));
  }

  @GetMapping("/members/{memberId}/sessions")
  public PagedModel<AdminStudySessionResponse> getSessions(@PathVariable UUID memberId, @RequestParam(defaultValue = "0") @Min(0) int page,
      @AuthenticationPrincipal Jwt jwt) {
    return new PagedModel<>(adminStudyService.getSessions(memberId, page, admin(jwt)));
  }

  @PostMapping("/sessions/{id}/remove")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@PathVariable UUID id, @Valid @RequestBody StudyReasonRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminStudyService.remove(id, request.reason().strip(), admin(jwt));
  }

  @PostMapping("/sessions/{id}/restore")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void restore(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    adminStudyService.restore(id, admin(jwt));
  }

  @PostMapping("/members/{memberId}/exclude")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void exclude(@PathVariable UUID memberId, @Valid @RequestBody StudyReasonRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminStudyService.exclude(memberId, request.reason().strip(), admin(jwt));
  }

  @PostMapping("/members/{memberId}/include")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void include(@PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt) {
    adminStudyService.include(memberId, admin(jwt));
  }

  @GetMapping("/actions")
  public List<AdminActionResponse> getActions() {
    return adminStudyService.getActions();
  }

  private String admin(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
