package com.twinfang.sejongcampus.inquiry.application.controller;

import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryResponse;
import com.twinfang.sejongcampus.inquiry.application.service.InquiryService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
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
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/inquiries")
@RequiredArgsConstructor
public class InquiryController {

  private final InquiryService inquiryService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<InquiryResponse> getMine(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(1000) int size) {
    return new PagedModel<>(inquiryService.getMine(memberId(jwt), page, size));
  }

  @GetMapping("/{id}")
  public InquiryResponse getOne(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return inquiryService.getMine(id, memberId(jwt));
  }

  @GetMapping("/{id}/images/{fileId}/content")
  public ResponseEntity<Resource> getImage(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(inquiryService.getImage(id, fileId, memberId(jwt)), CacheControl.noStore());
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public InquiryResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody InquiryRequest request) {
    return inquiryService.create(memberId(jwt), request);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
