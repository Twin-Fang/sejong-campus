package com.twinfang.sejongcampus.appadmin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.LoginUnlockRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.LoginUnlockResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminMemberService;
import com.twinfang.sejongcampus.admin.application.service.PendingService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.appadmin.application.dto.request.AppSettingsUpdateRequest;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminMeResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppPendingResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppSettingsResponse;
import com.twinfang.sejongcampus.appadmin.application.service.AppAdminService;
import com.twinfang.sejongcampus.appadmin.application.service.AppAdminSettingService;
import com.twinfang.sejongcampus.appadmin.infrastructure.config.AppAdminFilter;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.file.application.service.KeptFileAccess;
import com.twinfang.sejongcampus.popup.application.dto.request.PopupNoticeRequest;
import com.twinfang.sejongcampus.popup.application.dto.response.AdminPopupNoticeResponse;
import com.twinfang.sejongcampus.popup.application.service.PopupNoticeService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 등록한 학생이 앱에서 보는 처리할 일의 건수와 급한 설정 */
@RestController
@RequestMapping("/api/app-admin")
@RequiredArgsConstructor
public class AppAdminController {

  private final AppAdminService appAdminService;
  private final AppAdminSettingService appAdminSettingService;
  private final PendingService pendingService;
  private final PopupNoticeService popupNoticeService;
  private final AdminMemberService adminMemberService;
  private final KeptFileAccess keptFileAccess;
  private final FileDownload fileDownload;

  /** 얼굴이나 지문을 확인하고 관리 화면을 열 때마다 부른다 */
  @PostMapping("/visits")
  @AdminAccess
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void open(@AuthenticationPrincipal Jwt jwt) {
    appAdminService.open(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/me")
  @AdminAccess
  public AppAdminMeResponse getMe(@RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    return AppAdminMeResponse.of(admin);
  }

  @GetMapping("/pending")
  @AdminAccess
  public AppPendingResponse getPending(@RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    return AppPendingResponse.of(pendingService.getPending().visibleTo(admin));
  }

  @GetMapping("/settings")
  @AdminAccess({AdminPermission.APP_MAINTENANCE, AdminPermission.APP_VERSION, AdminPermission.DAILY_ANSWERS})
  public AppSettingsResponse getSettings() {
    return appAdminSettingService.getSettings();
  }

  @PutMapping("/settings")
  @AdminAccess({AdminPermission.APP_MAINTENANCE, AdminPermission.APP_VERSION, AdminPermission.DAILY_ANSWERS})
  public AppSettingsResponse updateSettings(@Valid @RequestBody AppSettingsUpdateRequest request,
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return appAdminSettingService.update(request.values(), admin, adminName);
  }

  @GetMapping("/popup-notices")
  @AdminAccess(AdminPermission.POPUP_NOTICE)
  public List<AdminPopupNoticeResponse> getPopupNotices() {
    return popupNoticeService.getNotices();
  }

  @PostMapping("/popup-notices")
  @AdminAccess(AdminPermission.POPUP_NOTICE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void createPopupNotice(@Valid @RequestBody PopupNoticeRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    popupNoticeService.create(request, adminName);
  }

  @PutMapping("/popup-notices/{id}")
  @AdminAccess(AdminPermission.POPUP_NOTICE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updatePopupNotice(@PathVariable UUID id, @Valid @RequestBody PopupNoticeRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    popupNoticeService.update(id, request, adminName);
  }

  // 학번이 접속 로그에 남지 않게 주소가 아니라 본문으로 받는다
  @PostMapping("/login-unlock")
  @AdminAccess(AdminPermission.LOGIN_UNLOCK)
  public LoginUnlockResponse unlockLogin(@Valid @RequestBody LoginUnlockRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return new LoginUnlockResponse(adminMemberService.unlockLogin(request.studentId(), adminName));
  }

  /** 학생이 지운 글에 남긴 파일. 신고 목록의 url이 /api/admin/files/로 시작하면 이 주소로 받는다 */
  @GetMapping("/files/{id}/content")
  @AdminAccess({AdminPermission.COMMUNITY_REPORT, AdminPermission.CHAT_REPORT, AdminPermission.FEED_REPORT, AdminPermission.STUDENT_NEWS_REPORT, AdminPermission.STUDENT_NEWS, AdminPermission.EXAM_REPORT, AdminPermission.MEMBER_ACTIVITY, AdminPermission.SHOP, AdminPermission.QUIZ, AdminPermission.MARKET, AdminPermission.GATHER, AdminPermission.CHAT_VIEW, AdminPermission.CLUB_RUN, AdminPermission.SHOWCASE})
  public ResponseEntity<Resource> getKeptFile(@PathVariable UUID id, @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    return fileDownload.respond(keptFileAccess.get(id, admin), CacheControl.noStore());
  }
}
