package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 학생이 지운 글에 남긴 파일. 그 글을 다루는 권한이 있는 관리자에게만 준다 */
@Service
@RequiredArgsConstructor
public class KeptFileAccess {

  private final FileService fileService;

  public StoredFile get(UUID id, CurrentAdmin admin) {
    StoredFile file = fileService.getKept(id);
    if (!isAllowed(file.getPurpose(), admin)) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
    return file;
  }

  private boolean isAllowed(FilePurpose purpose, CurrentAdmin admin) {
    return switch (purpose) {
      case CHAT_IMAGE, CHAT_FILE -> admin.has(AdminPermission.CHAT_VIEW) || admin.has(AdminPermission.CHAT_REPORT);
      case COMMUNITY_ATTACHMENT, MARKET_IMAGE -> hasActivityOr(admin, AdminPermission.COMMUNITY_REPORT)
          || admin.has(AdminPermission.MARKET) || admin.has(AdminPermission.GATHER);
      case FEED_IMAGE, STORY_IMAGE -> hasActivityOr(admin, AdminPermission.FEED_REPORT) || admin.has(AdminPermission.CHAT_VIEW);
      case EXAM_MATERIAL -> hasActivityOr(admin, AdminPermission.EXAM_REPORT);
      case SHOP_REVIEW_IMAGE, SHOP_DEAL_IMAGE -> hasActivityOr(admin, AdminPermission.SHOP);
      case QUIZ_IMAGE -> hasActivityOr(admin, AdminPermission.QUIZ);
      case SHOWCASE_IMAGE -> hasActivityOr(admin, AdminPermission.SHOWCASE);
      case CLUB_POST_IMAGE -> hasActivityOr(admin, AdminPermission.CLUB_RUN);
      case STUDENT_NEWS_POSTER -> hasActivityOr(admin, AdminPermission.STUDENT_NEWS) || admin.has(AdminPermission.STUDENT_NEWS_REPORT);
      default -> admin.has(AdminPermission.MEMBER_ACTIVITY);
    };
  }

  private boolean hasActivityOr(CurrentAdmin admin, AdminPermission permission) {
    return admin.has(AdminPermission.MEMBER_ACTIVITY) || admin.has(permission);
  }
}
