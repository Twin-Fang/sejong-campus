package com.twinfang.sejongcampus.exam.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamBlockRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamBlockResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamSimilarityResponse;
import com.twinfang.sejongcampus.exam.application.service.AdminExamReuploadService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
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
public class AdminExamReuploadController {

  private final AdminExamReuploadService reuploadService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/blocks")
  public PagedModel<ExamBlockResponse> getBlocks(@RequestParam(defaultValue = "false") boolean handled,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(reuploadService.getBlocks(handled, page));
  }

  @PutMapping("/blocks/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleBlock(@PathVariable UUID id, @Valid @RequestBody ExamBlockRequest request, @AuthenticationPrincipal Jwt jwt) {
    reuploadService.handleBlock(id, request.allowed(), adminAuthService.displayName(jwt.getSubject()));
  }

  @GetMapping("/similarities")
  public PagedModel<ExamSimilarityResponse> getSimilarities(@RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(reuploadService.getSimilarities(page));
  }

  @GetMapping("/{id}/files/{fileId}/pages/{page}")
  public ResponseEntity<byte[]> getPage(@PathVariable UUID id, @PathVariable UUID fileId, @PathVariable @Min(0) int page) throws IOException {
    return ResponseEntity.ok().contentType(MediaType.IMAGE_PNG).cacheControl(CacheControl.noStore()).body(reuploadService.getPage(id, fileId, page));
  }

  @PutMapping("/similarities/{id}/dismissal")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void dismissSimilarity(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    reuploadService.dismissSimilarity(id, adminAuthService.displayName(jwt.getSubject()));
  }
}
