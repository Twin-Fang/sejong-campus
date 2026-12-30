package com.twinfang.sejongcampus.coursealias.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.coursealias.application.dto.request.CourseAliasRequest;
import com.twinfang.sejongcampus.coursealias.application.dto.response.CourseAliasResponse;
import com.twinfang.sejongcampus.coursealias.application.service.CourseAliasService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/course-aliases")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.COURSE_ALIAS)
public class AdminCourseAliasController {

  private final CourseAliasService aliasService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<CourseAliasResponse> search(@RequestParam(defaultValue = "") String query,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(aliasService.search(query, page, size));
  }

  @PutMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@Valid @RequestBody CourseAliasRequest request, @AuthenticationPrincipal Jwt jwt) {
    aliasService.update(request, adminAuthService.displayName(jwt.getSubject()));
  }
}
