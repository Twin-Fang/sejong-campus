package com.twinfang.sejongcampus.file.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.file.application.service.KeptFileAccess;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 학생이 지운 글에 남긴 사진과 파일 */
@RestController
@RequestMapping("/api/admin/files")
@RequiredArgsConstructor
public class AdminFileController {

  private final KeptFileAccess keptFileAccess;
  private final FileDownload fileDownload;

  @GetMapping("/{id}/content")
  @AdminAccess({AdminPermission.COMMUNITY_REPORT, AdminPermission.CHAT_REPORT, AdminPermission.FEED_REPORT, AdminPermission.STUDENT_NEWS_REPORT, AdminPermission.STUDENT_NEWS, AdminPermission.EXAM_REPORT, AdminPermission.MEMBER_ACTIVITY, AdminPermission.SHOP, AdminPermission.QUIZ, AdminPermission.MARKET, AdminPermission.GATHER, AdminPermission.CHAT_VIEW, AdminPermission.CLUB_RUN, AdminPermission.SHOWCASE})
  public ResponseEntity<Resource> getKept(@PathVariable UUID id, @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    return fileDownload.respond(keptFileAccess.get(id, admin), CacheControl.noStore());
  }
}
