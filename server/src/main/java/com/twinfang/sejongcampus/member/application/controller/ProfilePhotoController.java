package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.file.application.service.FileService;
import java.time.Duration;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class ProfilePhotoController {

  private final FileService fileService;
  private final FileDownload fileDownload;

  // 웹의 관리자는 학생과 다른 쿠키로 로그인해서 주소를 따로 둔다. 사진을 바꾸면 주소가 달라져서 기기에 남겨도 된다
  @GetMapping({"/api/profile-photos/{id}", "/api/admin/profile-photos/{id}"})
  @AdminAccess
  public ResponseEntity<Resource> getPhoto(@PathVariable UUID id) {
    return fileDownload.respondUnnamed(fileService.getProfilePhoto(id), CacheControl.maxAge(Duration.ofDays(1)).cachePrivate());
  }
}
