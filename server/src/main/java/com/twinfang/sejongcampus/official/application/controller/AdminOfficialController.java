package com.twinfang.sejongcampus.official.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.feed.application.service.AdminFeedService;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.official.application.dto.request.AdminOfficialRequest;
import com.twinfang.sejongcampus.official.application.dto.request.OfficialOperatorRequest;
import com.twinfang.sejongcampus.official.application.dto.request.OfficialReasonRequest;
import com.twinfang.sejongcampus.official.application.dto.response.AdminOfficialContentResponse;
import com.twinfang.sejongcampus.official.application.dto.response.AdminOfficialResponse;
import com.twinfang.sejongcampus.official.application.service.AdminOfficialService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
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
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/** 올린 것의 사진과 완전히 지우기는 /api/admin/feed/reports/{target}/{id}를 쓴다 */
@RestController
@RequestMapping("/api/admin/official-accounts")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.OFFICIAL)
public class AdminOfficialController {

  private final AdminOfficialService officialService;
  private final AdminFeedService feedService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  @AdminAccess({AdminPermission.OFFICIAL, AdminPermission.STUDENT_NEWS, AdminPermission.SHOP})
  public List<AdminOfficialResponse> getAccounts() {
    return officialService.getAccounts();
  }

  @GetMapping("/{id}")
  public AdminOfficialResponse getAccount(@PathVariable UUID id) {
    return officialService.getAccount(id);
  }

  @GetMapping("/{id}/contents")
  public PagedModel<AdminOfficialContentResponse> getContents(@PathVariable UUID id, @RequestParam FeedTarget target,
      @RequestParam(defaultValue = "0") @Min(0) int page, @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(officialService.getContents(id, target, page, size));
  }

  @GetMapping("/{id}/actions")
  public List<AdminActionResponse> getActions(@PathVariable UUID id) {
    return officialService.getActions(id);
  }

  @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@Valid @RequestPart AdminOfficialRequest account, @RequestPart(required = false) MultipartFile file,
      @AuthenticationPrincipal Jwt jwt) {
    return new CreatedResponse(officialService.create(account, file, adminName(jwt)));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody AdminOfficialRequest request, @AuthenticationPrincipal Jwt jwt) {
    officialService.update(id, request, adminName(jwt));
  }

  @PutMapping(value = "/{id}/logo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeLogo(@PathVariable UUID id, @RequestPart MultipartFile file, @AuthenticationPrincipal Jwt jwt) {
    officialService.changeLogo(id, file, adminName(jwt));
  }

  @PutMapping("/{id}/leader")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeLeader(@PathVariable UUID id, @Valid @RequestBody OfficialOperatorRequest request, @AuthenticationPrincipal Jwt jwt) {
    officialService.changeLeader(id, request.studentId(), adminName(jwt));
  }

  @PostMapping("/{id}/operators")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addOperator(@PathVariable UUID id, @Valid @RequestBody OfficialOperatorRequest request, @AuthenticationPrincipal Jwt jwt) {
    officialService.addOperator(id, request.studentId(), adminName(jwt));
  }

  @DeleteMapping("/{id}/operators/{memberId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeOperator(@PathVariable UUID id, @PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt) {
    officialService.removeOperator(id, memberId, adminName(jwt));
  }

  @PostMapping("/{id}/stop")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void stop(@PathVariable UUID id, @Valid @RequestBody OfficialReasonRequest request, @AuthenticationPrincipal Jwt jwt) {
    officialService.stop(id, request.reason(), adminName(jwt));
  }

  @PostMapping("/{id}/resume")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resume(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    officialService.resume(id, adminName(jwt));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    officialService.delete(id, adminName(jwt));
  }

  @PostMapping("/{id}/restore")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void restore(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    officialService.restore(id, adminName(jwt));
  }

  @PostMapping("/{id}/purge")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void purge(@PathVariable UUID id, @Valid @RequestBody OfficialReasonRequest request, @AuthenticationPrincipal Jwt jwt) {
    officialService.purge(id, request.reason(), adminName(jwt));
  }

  @PutMapping("/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleReports(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    officialService.handleReports(id, adminName(jwt));
  }

  @PostMapping("/contents/{target}/{contentId}/hide")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void hide(@PathVariable FeedTarget target, @PathVariable UUID contentId, @Valid @RequestBody OfficialReasonRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    feedService.hideOfficial(target, contentId, request.reason().strip(), adminName(jwt));
  }

  @PostMapping("/contents/{target}/{contentId}/show")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void show(@PathVariable FeedTarget target, @PathVariable UUID contentId, @AuthenticationPrincipal Jwt jwt) {
    feedService.showOfficial(target, contentId, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
