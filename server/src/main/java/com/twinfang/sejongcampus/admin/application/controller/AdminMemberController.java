package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.SuspendRequest;
import com.twinfang.sejongcampus.admin.application.dto.request.WithdrawMemberRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminActivityResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberCountsResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberSummaryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.MemberActivityResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.application.service.AdminMemberService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.core.MemberActivityKind;
import com.twinfang.sejongcampus.admin.core.MemberSeen;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.member.application.dto.response.SuspensionResponse;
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
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.MEMBER_VIEW)
public class AdminMemberController {

  private final AdminMemberService adminMemberService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/members")
  public PagedModel<AdminMemberSummaryResponse> search(@RequestParam(defaultValue = "") String query,
      @RequestParam(required = false) MemberSeen seen,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.search(query, false, seen, page, size));
  }

  @GetMapping("/members/counts")
  public AdminMemberCountsResponse getCounts() {
    return adminMemberService.getCounts();
  }

  @GetMapping("/members/{id}")
  public AdminMemberResponse getMember(@PathVariable UUID id, @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    AdminMemberResponse member = adminMemberService.getMember(id, admin.name());
    return admin.has(AdminPermission.MEMBER_GRADE) ? member : member.withoutGrades();
  }

  @GetMapping("/members/{id}/questions")
  @AdminAccess(AdminPermission.QUESTION_VIEW)
  public PagedModel<AdminQuestionResponse> getMemberQuestions(@PathVariable UUID id,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.getMemberQuestions(id, page, size));
  }

  @GetMapping("/members/{id}/activities")
  @AdminAccess(AdminPermission.MEMBER_ACTIVITY)
  public PagedModel<MemberActivityResponse> getMemberActivities(@PathVariable UUID id,
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin,
      @RequestParam(required = false) MemberActivityKind kind,
      @RequestParam(defaultValue = "false") boolean deleted,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.getMemberActivities(id, admin, kind, deleted, page, size));
  }

  @PostMapping("/members/{id}/suspensions")
  @AdminAccess(AdminPermission.MEMBER_SUSPEND)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void suspend(@PathVariable UUID id, @Valid @RequestBody SuspendRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminMemberService.suspend(id, request, adminName(jwt));
  }

  @DeleteMapping("/members/{id}/photo")
  @AdminAccess({AdminPermission.MEMBER_PHOTO, AdminPermission.PROFILE_REPORT})
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deletePhoto(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    adminMemberService.deletePhoto(id, adminName(jwt));
  }

  @PostMapping("/members/{id}/withdraw")
  @AdminAccess(AdminPermission.MEMBER_WITHDRAW)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void withdraw(@PathVariable UUID id, @Valid @RequestBody WithdrawMemberRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    adminMemberService.withdraw(id, request.studentId(), adminName(jwt));
  }

  @GetMapping("/suspensions")
  public PagedModel<SuspensionResponse> getSuspensions(
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.getActiveSuspensions(page, size));
  }

  @PostMapping("/suspensions/{id}/lift")
  @AdminAccess(AdminPermission.MEMBER_SUSPEND)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void lift(@PathVariable long id, @AuthenticationPrincipal Jwt jwt) {
    adminMemberService.lift(id, adminName(jwt));
  }

  @GetMapping("/questions")
  @AdminAccess(AdminPermission.QUESTION_VIEW)
  public PagedModel<AdminQuestionResponse> getQuestions(
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.getQuestions(page, size));
  }

  @GetMapping("/activities")
  @AdminAccess(AdminPermission.MEMBER_ACTIVITY)
  public PagedModel<MemberActivityResponse> getActivities(
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin,
      @RequestParam(required = false) MemberActivityKind kind,
      @RequestParam(defaultValue = "false") boolean deleted,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.getMemberActivities(null, admin, kind, deleted, page, size));
  }

  @GetMapping("/activity")
  @AdminAccess(AdminPermission.MEMBER_ACTIVITY)
  public AdminActivityResponse getActivity() {
    return adminMemberService.getActivity();
  }

  @GetMapping("/actions")
  @AdminAccess(AdminPermission.ACTION_LOG)
  public PagedModel<AdminActionResponse> getActions(
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminMemberService.getActions(page, size));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
