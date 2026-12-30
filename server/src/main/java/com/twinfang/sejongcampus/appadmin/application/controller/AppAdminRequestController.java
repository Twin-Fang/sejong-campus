package com.twinfang.sejongcampus.appadmin.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.appadmin.infrastructure.config.AppAdminFilter;
import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationStatusRequest;
import com.twinfang.sejongcampus.club.application.service.AdminClubService;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PendingApplication;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryAnswerRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryStatusRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.response.AdminInquiryResponse;
import com.twinfang.sejongcampus.inquiry.application.service.AdminInquiryService;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseStatusRequest;
import com.twinfang.sejongcampus.showcase.application.dto.response.AdminShowcaseResponse;
import com.twinfang.sejongcampus.showcase.application.service.AdminShowcaseService;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsActionRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.service.AdminStudentNewsService;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsTab;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 등록한 학생이 앱에서 처리하는 문의와 신청 */
@RestController
@RequestMapping("/api/app-admin")
@RequiredArgsConstructor
public class AppAdminRequestController {

  private final AdminInquiryService adminInquiryService;
  private final AdminClubService adminClubService;
  private final AdminShowcaseService adminShowcaseService;
  private final AdminStudentNewsService adminStudentNewsService;
  private final FileDownload fileDownload;

  @GetMapping("/inquiries")
  @AdminAccess(AdminPermission.INQUIRY)
  public PagedModel<AdminInquiryResponse> getInquiries(
      @RequestParam(required = false) InquiryType type,
      @RequestParam(defaultValue = "OPEN") InquiryStatus status,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminInquiryService.getInquiries(type, status, page, size));
  }

  @GetMapping("/inquiries/{id}")
  @AdminAccess(AdminPermission.INQUIRY)
  public AdminInquiryResponse getInquiry(@PathVariable UUID id) {
    return adminInquiryService.getInquiry(id);
  }

  @GetMapping("/inquiries/{id}/images/{fileId}/content")
  @AdminAccess(AdminPermission.INQUIRY)
  public ResponseEntity<Resource> getInquiryImage(@PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(adminInquiryService.getImage(id, fileId), CacheControl.noStore());
  }

  @PutMapping("/inquiries/{id}/status")
  @AdminAccess(AdminPermission.INQUIRY)
  public AdminInquiryResponse changeInquiryStatus(@PathVariable UUID id, @Valid @RequestBody InquiryStatusRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return adminInquiryService.changeStatus(id, request, adminName);
  }

  @PutMapping("/inquiries/{id}/answer")
  @AdminAccess(AdminPermission.INQUIRY)
  public AdminInquiryResponse answerInquiry(@PathVariable UUID id, @Valid @RequestBody InquiryAnswerRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return adminInquiryService.answer(id, request, adminName);
  }

  @GetMapping("/club-applications")
  @AdminAccess(AdminPermission.CLUB)
  public List<PendingApplication> getClubApplications() {
    return adminClubService.getPending();
  }

  @PutMapping("/club-applications/{id}/status")
  @AdminAccess(AdminPermission.CLUB)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleClubApplication(@PathVariable UUID id, @Valid @RequestBody ClubApplicationStatusRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminClubService.handle(id, request, adminName);
  }

  @GetMapping("/showcases")
  @AdminAccess(AdminPermission.SHOWCASE)
  public PagedModel<AdminShowcaseResponse> getShowcaseApplications(
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminShowcaseService.getShowcases(ShowcaseStatus.PENDING, page, size));
  }

  @PutMapping("/showcases/{id}/status")
  @AdminAccess(AdminPermission.SHOWCASE)
  public AdminShowcaseResponse handleShowcaseApplication(@PathVariable UUID id, @Valid @RequestBody ShowcaseStatusRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return adminShowcaseService.handleApplication(id, request, adminName);
  }

  @GetMapping("/student-news")
  @AdminAccess(AdminPermission.STUDENT_NEWS)
  public PagedModel<AdminStudentNewsResponse> getStudentNewsApplications(
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminStudentNewsService.getNews(StudentNewsTab.PENDING, page, size));
  }

  @GetMapping("/student-news/{id}/posters/{posterId}")
  @AdminAccess(AdminPermission.STUDENT_NEWS)
  public ResponseEntity<Resource> getStudentNewsPoster(@PathVariable UUID id, @PathVariable UUID posterId) {
    return fileDownload.respond(adminStudentNewsService.getPoster(id, posterId), CacheControl.noStore());
  }

  @PutMapping("/student-news/{id}/status")
  @AdminAccess(AdminPermission.STUDENT_NEWS)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleStudentNewsApplication(@PathVariable UUID id, @Valid @RequestBody StudentNewsActionRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminStudentNewsService.handleApplication(id, request, adminName);
  }
}
