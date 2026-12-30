package com.twinfang.sejongcampus.campus.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.campus.application.dto.request.CampusEventUpdateRequest;
import com.twinfang.sejongcampus.campus.application.dto.response.AdminCampusEventResponse;
import com.twinfang.sejongcampus.campus.application.service.CampusService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/campus/events")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CAMPUS)
public class AdminCampusController {

  private final CampusService campusService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<AdminCampusEventResponse> getEvents() {
    return campusService.getAdminEvents();
  }

  @PutMapping("/{noticeId}")
  public AdminCampusEventResponse update(@PathVariable UUID noticeId, @Valid @RequestBody CampusEventUpdateRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return campusService.updateEvent(noticeId, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
