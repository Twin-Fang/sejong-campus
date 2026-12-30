package com.twinfang.sejongcampus.timetable.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.timetable.application.dto.request.CurriculumUploadRequest;
import com.twinfang.sejongcampus.timetable.application.dto.response.CurriculumResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.CurriculumUploadResponse;
import com.twinfang.sejongcampus.timetable.application.service.CurriculumService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/curriculum")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CURRICULUM)
public class AdminCurriculumController {

  private final CurriculumService curriculumService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public CurriculumResponse getStatus() {
    return curriculumService.getStatus();
  }

  @GetMapping(value = "/file", produces = MediaType.APPLICATION_JSON_VALUE)
  public String getFile() {
    return curriculumService.getContent();
  }

  @PostMapping
  public CurriculumUploadResponse upload(@Valid @RequestBody CurriculumUploadRequest request, @AuthenticationPrincipal Jwt jwt) {
    return curriculumService.upload(request.content(), adminAuthService.displayName(jwt.getSubject()));
  }
}
