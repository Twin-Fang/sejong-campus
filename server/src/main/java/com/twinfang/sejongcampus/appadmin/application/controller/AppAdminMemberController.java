package com.twinfang.sejongcampus.appadmin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.SuspendRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberCountsResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminMemberService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.appadmin.application.dto.request.AppMemberSearchRequest;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppMemberActivityResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppMemberResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppMemberSummaryResponse;
import com.twinfang.sejongcampus.appadmin.infrastructure.config.AppAdminFilter;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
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

/** 등록한 학생이 앱에서 하는 학생 관리. 탈퇴, 성적, 다른 학생과의 채팅, AI 질문은 웹에만 있다 */
@RestController
@RequestMapping("/api/app-admin/members")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.MEMBER_VIEW)
public class AppAdminMemberController {

  private static final int PAGE_SIZE = 20;

  private final AdminMemberService adminMemberService;

  @GetMapping("/counts")
  public AdminMemberCountsResponse getCounts() {
    return adminMemberService.getCounts();
  }

  // 학번과 이름이 접속 로그에 남지 않게 주소가 아니라 본문으로 받는다
  @PostMapping("/search")
  public PagedModel<AppMemberSummaryResponse> search(@Valid @RequestBody AppMemberSearchRequest request) {
    return new PagedModel<>(adminMemberService.search(request.query(), request.suspendedOnly(), request.seen(), request.page(), PAGE_SIZE)
        .map(AppMemberSummaryResponse::of));
  }

  @GetMapping("/{id}")
  public AppMemberResponse getMember(@PathVariable UUID id, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return AppMemberResponse.of(adminMemberService.getMember(id, adminName));
  }

  @GetMapping("/{id}/activities")
  @AdminAccess(AdminPermission.MEMBER_ACTIVITY)
  public PagedModel<AppMemberActivityResponse> getActivities(@PathVariable UUID id, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(adminMemberService.getAppActivities(id, page, PAGE_SIZE).map(AppMemberActivityResponse::of));
  }

  @PostMapping("/{id}/suspensions")
  @AdminAccess(AdminPermission.MEMBER_SUSPEND)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void suspend(@PathVariable UUID id, @Valid @RequestBody SuspendRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminMemberService.suspend(id, request, adminName);
  }

  @DeleteMapping("/{id}/photo")
  @AdminAccess(AdminPermission.MEMBER_PHOTO)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deletePhoto(@PathVariable UUID id, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminMemberService.deletePhoto(id, adminName);
  }

  @PostMapping("/suspensions/{id}/lift")
  @AdminAccess(AdminPermission.MEMBER_SUSPEND)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void lift(@PathVariable long id, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminMemberService.lift(id, adminName);
  }
}
