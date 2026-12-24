package com.twinfang.sejongcampus.academic.application.controller;

import com.twinfang.sejongcampus.academic.application.dto.request.AcademicReceiveRequest;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.GraduationPlanResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.NextCoursesResponse;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.application.service.GraduationPlanService;
import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.academic.core.CurrentGrades;
import com.twinfang.sejongcampus.academic.core.SchoolFinance;
import com.twinfang.sejongcampus.academic.infrastructure.client.SchoolRecordReader;
import com.twinfang.sejongcampus.auth.application.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/academic")
@RequiredArgsConstructor
public class AcademicController {

  private final AcademicService academicService;
  private final AuthService authService;
  private final GraduationPlanService graduationPlanService;
  private final SchoolSessionService schoolSessionService;
  private final SchoolRecordReader schoolRecordReader;

  @GetMapping
  public AcademicResponse getAcademic(@AuthenticationPrincipal Jwt jwt) {
    return academicService.getAcademic(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/plan")
  public GraduationPlanResponse getPlan(@AuthenticationPrincipal Jwt jwt) {
    return graduationPlanService.getPlan(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/next-courses")
  public NextCoursesResponse getNextCourses(@AuthenticationPrincipal Jwt jwt) {
    return academicService.getNextCourses(UUID.fromString(jwt.getSubject()));
  }

  // 금액과 이번 학기 점수는 저장하지 않고 볼 때마다 학교에서 읽는다
  @GetMapping("/finance")
  public SchoolFinance getFinance(@AuthenticationPrincipal Jwt jwt) {
    return schoolSessionService.call(UUID.fromString(jwt.getSubject()), schoolRecordReader::readFinance);
  }

  @GetMapping("/current-grades")
  public CurrentGrades getCurrentGrades(@AuthenticationPrincipal Jwt jwt) {
    return schoolSessionService.call(UUID.fromString(jwt.getSubject()), schoolRecordReader::readCurrentGrades);
  }

  // 동의한 것으로 보고 지금 받아서 돌려준다
  @PostMapping
  public AcademicResponse receive(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody AcademicReceiveRequest request,
      HttpServletRequest httpRequest) {
    UUID memberId = UUID.fromString(jwt.getSubject());
    authService.receiveAcademic(memberId, request.password(), httpRequest.getRemoteAddr());
    return academicService.getAcademic(memberId);
  }

  @DeleteMapping("/consent")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void withdrawConsent(@AuthenticationPrincipal Jwt jwt) {
    academicService.withdrawConsent(UUID.fromString(jwt.getSubject()));
  }
}
