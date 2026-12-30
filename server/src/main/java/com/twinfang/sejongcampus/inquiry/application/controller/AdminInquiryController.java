package com.twinfang.sejongcampus.inquiry.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryAnswerRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryStatusRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.response.AdminInquiryResponse;
import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryCountResponse;
import com.twinfang.sejongcampus.inquiry.application.service.AdminInquiryService;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/inquiries")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.INQUIRY)
public class AdminInquiryController {

  private final AdminInquiryService adminInquiryService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<AdminInquiryResponse> getInquiries(
      @RequestParam(required = false) InquiryType type,
      @RequestParam(defaultValue = "OPEN") InquiryStatus status,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(1000) int size) {
    return new PagedModel<>(adminInquiryService.getInquiries(type, status, page, size));
  }

  @GetMapping("/counts")
  public List<InquiryCountResponse> getCounts() {
    return adminInquiryService.getCounts();
  }

  @GetMapping("/{id}/images/{fileId}/content")
  public ResponseEntity<Resource> getImage(@PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(adminInquiryService.getImage(id, fileId), CacheControl.noStore());
  }

  @PutMapping("/{id}/status")
  public AdminInquiryResponse changeStatus(@PathVariable UUID id, @Valid @RequestBody InquiryStatusRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminInquiryService.changeStatus(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}/answer")
  public AdminInquiryResponse answer(@PathVariable UUID id, @Valid @RequestBody InquiryAnswerRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminInquiryService.answer(id, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
