package com.twinfang.sejongcampus.exam.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamModerationRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse;
import com.twinfang.sejongcampus.exam.application.service.ExamService;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/exams")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.EXAM_REPORT)
public class AdminExamController {

  private final ExamService examService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<AdminExamResponse> getExams(@RequestParam(defaultValue = "false") boolean removed,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(examService.getForAdmin(removed, page));
  }

  @GetMapping("/{id}/files/{fileId}/content")
  @AdminAccess({AdminPermission.EXAM_REPORT, AdminPermission.EXAM_REFUND})
  public ResponseEntity<Resource> getFile(@PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(examService.getFileForAdmin(id, fileId), CacheControl.noStore());
  }

  @PutMapping("/{id}/moderation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void moderate(@PathVariable UUID id, @Valid @RequestBody ExamModerationRequest request, @AuthenticationPrincipal Jwt jwt) {
    examService.moderate(id, request.action(), adminAuthService.displayName(jwt.getSubject()));
  }
}
