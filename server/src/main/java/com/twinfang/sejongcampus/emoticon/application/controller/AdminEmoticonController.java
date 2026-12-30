package com.twinfang.sejongcampus.emoticon.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.emoticon.application.dto.request.AdminEmoticonPackRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.request.EmoticonPackStatusRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.response.AdminEmoticonPackResponse;
import com.twinfang.sejongcampus.emoticon.application.service.AdminEmoticonService;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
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
@RequestMapping("/api/admin/emoticon-packs")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.EMOTICON)
public class AdminEmoticonController {

  private final AdminEmoticonService adminEmoticonService;
  private final FileService fileService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AdminEmoticonPackResponse> getPacks(
      @RequestParam(defaultValue = "PENDING") EmoticonPackStatus status,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminEmoticonService.getPacks(status, page, size));
  }

  @GetMapping("/{id}")
  public AdminEmoticonPackResponse getPack(@PathVariable UUID id) {
    return adminEmoticonService.getPack(id);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public AdminEmoticonPackResponse create(@Valid @RequestBody AdminEmoticonPackRequest request, @AuthenticationPrincipal Jwt jwt) {
    return adminEmoticonService.create(request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}")
  public AdminEmoticonPackResponse update(@PathVariable UUID id, @Valid @RequestBody AdminEmoticonPackRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminEmoticonService.update(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}/status")
  public AdminEmoticonPackResponse changeStatus(@PathVariable UUID id, @Valid @RequestBody EmoticonPackStatusRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminEmoticonService.changeStatus(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PostMapping(path = "/images", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.CREATED)
  public FileResponse uploadImage(@RequestParam MultipartFile file) {
    return fileService.upload(null, FilePurpose.EMOTICON_IMAGE, file);
  }
}
