package com.twinfang.sejongcampus.studentnews.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsActionRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.ReportedStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.service.AdminStudentNewsService;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsTab;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.Map;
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
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/admin/student-news")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.STUDENT_NEWS)
public class AdminStudentNewsController {

  private final AdminStudentNewsService adminStudentNewsService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<AdminStudentNewsResponse> getNews(
      @RequestParam(defaultValue = "PENDING") StudentNewsTab tab,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminStudentNewsService.getNews(tab, page, size));
  }

  @GetMapping("/counts")
  public Map<StudentNewsTab, Long> getCounts() {
    return adminStudentNewsService.getCounts();
  }

  @GetMapping("/reports")
  @AdminAccess(AdminPermission.STUDENT_NEWS_REPORT)
  public PagedModel<ReportedStudentNewsResponse> getReported(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminStudentNewsService.getReported(open, page, size));
  }

  @GetMapping("/{id}")
  @AdminAccess({AdminPermission.STUDENT_NEWS, AdminPermission.STUDENT_NEWS_REPORT})
  public AdminStudentNewsResponse getOne(@PathVariable UUID id) {
    return adminStudentNewsService.getOne(id);
  }

  @GetMapping("/{id}/posters/{posterId}")
  @AdminAccess({AdminPermission.STUDENT_NEWS, AdminPermission.STUDENT_NEWS_REPORT})
  public ResponseEntity<Resource> getPoster(@PathVariable UUID id, @PathVariable UUID posterId) {
    return fileDownload.respond(adminStudentNewsService.getPoster(id, posterId), CacheControl.noStore());
  }

  /** 올리기만 하고 쓰지 않은 포스터는 하루 뒤에 지운다 */
  @PostMapping(value = "/posters", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.CREATED)
  public FileResponse uploadPoster(@RequestParam MultipartFile file) {
    return adminStudentNewsService.uploadPoster(file);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@Valid @RequestBody StudentNewsRequest request, @AuthenticationPrincipal Jwt jwt) {
    return new CreatedResponse(adminStudentNewsService.create(request, name(jwt)));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody StudentNewsRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminStudentNewsService.update(id, request, name(jwt));
  }

  @PutMapping("/{id}/status")
  @AdminAccess({AdminPermission.STUDENT_NEWS, AdminPermission.STUDENT_NEWS_REPORT})
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handle(@PathVariable UUID id, @Valid @RequestBody StudentNewsActionRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminStudentNewsService.handle(id, request, name(jwt));
  }

  private String name(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
