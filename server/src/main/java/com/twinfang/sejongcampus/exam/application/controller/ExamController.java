package com.twinfang.sejongcampus.exam.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamCreateRequest;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamRefundRequest;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamReportRequest;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamSaleRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamDetailResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamSummaryResponse;
import com.twinfang.sejongcampus.exam.application.service.ExamRefundService;
import com.twinfang.sejongcampus.exam.application.service.ExamService;
import com.twinfang.sejongcampus.exam.core.ExamKind;
import com.twinfang.sejongcampus.exam.core.ExamView;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/exams")
@RequiredArgsConstructor
public class ExamController {

  private final ExamService examService;
  private final ExamRefundService examRefundService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<ExamSummaryResponse> getExams(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "ON_SALE") ExamView view, @RequestParam(defaultValue = "") @Size(max = 100) String query,
      @RequestParam(required = false) ExamKind kind, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(examService.getExams(view, memberId(jwt), query, kind, page));
  }

  @GetMapping("/{id}")
  public ExamDetailResponse getExam(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return examService.getExam(id, memberId(jwt));
  }

  @GetMapping("/{id}/preview")
  public ResponseEntity<byte[]> getPreview(@PathVariable UUID id) {
    return ResponseEntity.ok().contentType(MediaType.IMAGE_PNG).cacheControl(CacheControl.noStore()).body(examService.getPreview(id));
  }

  @GetMapping("/{id}/files/{fileId}/content")
  public ResponseEntity<Resource> getFile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID fileId)
      throws IOException {
    ExamService.Download download = examService.getFile(id, fileId, memberId(jwt));
    return fileDownload.respond(download.file(), download.content(), CacheControl.noStore());
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ExamCreateRequest request) {
    return new CreatedResponse(examService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}/sale")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setOnSale(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ExamSaleRequest request) {
    examService.setOnSale(id, memberId(jwt), request.onSale());
  }

  @PostMapping("/{id}/purchase")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  // price는 화면에서 안내한 가격이다. 먼저 설치한 앱은 보내지 않는다
  public void purchase(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @RequestParam(required = false) Integer price) {
    examService.purchase(id, memberId(jwt), price);
  }

  @PutMapping("/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void like(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    examService.like(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unlike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    examService.unlike(id, memberId(jwt));
  }

  @PutMapping("/{id}/dislike")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void dislike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    examService.dislike(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/dislike")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void undislike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    examService.undislike(id, memberId(jwt));
  }

  @PostMapping("/{id}/refund")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void requestRefund(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ExamRefundRequest request) {
    examRefundService.request(id, memberId(jwt), request);
  }

  @PostMapping("/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ExamReportRequest request) {
    examService.report(id, memberId(jwt), request.reason());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
