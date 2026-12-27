package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.feed.application.dto.response.AdminStickerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.ReportedFeedResponse;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedReportRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Written;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryStickerRepository;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.file.infrastructure.repository.StoredFileRepository;
import com.twinfang.sejongcampus.official.application.service.OfficialNotices;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminFeedService {

  private final FeedReportRepository reportRepository;
  private final FeedTargetRepository targetRepository;
  private final StoryStickerRepository stickerRepository;
  private final StoredFileRepository storedFileRepository;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;
  private final OfficialAccountRepository officialAccountRepository;
  private final OfficialNotices officialNotices;

  @Transactional(readOnly = true)
  public Page<ReportedFeedResponse> getReports(boolean open, int page, int size) {
    Page<ReportedFeedResponse> reports = reportRepository.find(open, PageRequest.of(page, size));
    List<UUID> ids = reports.stream().map(ReportedFeedResponse::id).toList();
    Map<UUID, List<FileResponse>> posts = fileService.findByTargets(FilePurpose.FEED_IMAGE, ids);
    Map<UUID, List<FileResponse>> stories = fileService.findByTargets(FilePurpose.STORY_IMAGE, ids);
    Map<UUID, List<FileResponse>> kept = fileService.findKept(ids);
    Map<UUID, List<AdminStickerResponse>> stickers = stickerRepository.findForAdmin(ids);
    return reports.map(report -> report.withFiles(
        (report.deletedAt() != null ? kept : report.target() == FeedTarget.STORY ? stories : posts).getOrDefault(report.id(), List.of()))
        .withStickers(stickers.getOrDefault(report.id(), List.of())));
  }

  public void handle(FeedTarget target, UUID id, ReportAction action, String adminName) {
    Written written = requireReviewable(target, id);
    if (written.accountId() != null && action != ReportAction.DISMISS) {
      changeOfficialHidden(target, id, action == ReportAction.HIDE ? "신고를 받아 확인했어요" : null, adminName);
      return;
    }
    switch (action) {
      case HIDE -> targetRepository.setHidden(target, id, true, null);
      case RESTORE -> targetRepository.setHidden(target, id, false, null);
      case DISMISS -> {
      }
    }
    finish(target, id, action.name(), written, adminName);
  }

  /** 단체의 이름으로 올린 것은 신고가 없어도 숨긴다. 까닭을 맡은 학생 모두에게 알린다 */
  public void hideOfficial(FeedTarget target, UUID id, String reason, String adminName) {
    changeOfficialHidden(target, id, reason, adminName);
  }

  public void showOfficial(FeedTarget target, UUID id, String adminName) {
    changeOfficialHidden(target, id, null, adminName);
  }

  private void changeOfficialHidden(FeedTarget target, UUID id, String reason, String adminName) {
    Written written = requireReviewable(target, id);
    OfficialAccount account = officialAccountRepository.find(written.accountId()).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    boolean hidden = reason != null;
    targetRepository.setHidden(target, id, hidden, reason);
    officialNotices.notifyOperators(account, account.name() + "에서 올린 " + target.getLabel() + (hidden ? " 하나를 숨겼어요" : " 하나를 다시 보이게 했어요"),
        hidden ? "까닭: " + reason : "이제 학생들이 볼 수 있어요.");
    finish(target, id, hidden ? "HIDE" : "RESTORE", hidden ? new Written(written.studentId(), written.content() + " · 까닭: " + reason, written.accountId()) : written, adminName);
  }

  /** 사진까지 지우며 되돌릴 수 없다. 학생이 먼저 지워 남겨 둔 사진도 지운다 */
  public void delete(FeedTarget target, UUID id, String adminName) {
    Written written = requireReviewable(target, id);
    targetRepository.delete(target, id, null);
    storedFileRepository.deleteForGood(id);
    finish(target, id, "DELETE", written, adminName);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(FeedTarget target, UUID id, UUID fileId) {
    requireReviewable(target, id);
    return fileService.getAttached(target == FeedTarget.STORY ? FilePurpose.STORY_IMAGE : FilePurpose.FEED_IMAGE, id, fileId);
  }

  // 단체의 이름으로 올린 것은 신고가 없어도 관리자가 본다
  private Written requireReviewable(FeedTarget target, UUID id) {
    return targetRepository.findWritten(target, id).filter(written -> written.accountId() != null || reportRepository.isReviewable(target, id))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // FEED_POST_HIDE, STORY_DELETE처럼 대상과 한 일을 이은 이름이다
  private void finish(FeedTarget target, UUID id, String action, Written written, String adminName) {
    reportRepository.handle(target, id, adminName);
    adminActionRepository.insert(adminName, AdminActionType.valueOf(target + "_" + action), written.studentId(), written.content(), written.accountId());
  }
}
