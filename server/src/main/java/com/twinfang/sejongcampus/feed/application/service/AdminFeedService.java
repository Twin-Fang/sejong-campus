package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.feed.application.dto.response.ReportedFeedResponse;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedReportRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Written;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.file.infrastructure.repository.StoredFileRepository;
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
  private final StoredFileRepository storedFileRepository;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<ReportedFeedResponse> getReports(boolean open, int page, int size) {
    Page<ReportedFeedResponse> reports = reportRepository.find(open, PageRequest.of(page, size));
    List<UUID> ids = reports.stream().map(ReportedFeedResponse::id).toList();
    Map<UUID, List<FileResponse>> posts = fileService.findByTargets(FilePurpose.FEED_IMAGE, ids);
    Map<UUID, List<FileResponse>> stories = fileService.findByTargets(FilePurpose.STORY_IMAGE, ids);
    Map<UUID, List<FileResponse>> kept = fileService.findKept(ids);
    return reports.map(report -> report.withFiles(
        (report.deletedAt() != null ? kept : report.target() == FeedTarget.STORY ? stories : posts).getOrDefault(report.id(), List.of())));
  }

  public void handle(FeedTarget target, UUID id, ReportAction action, String adminName) {
    Written written = requireReported(target, id);
    switch (action) {
      case HIDE -> targetRepository.setHidden(target, id, true);
      case RESTORE -> targetRepository.setHidden(target, id, false);
      case DISMISS -> {
      }
    }
    finish(target, id, action.name(), written, adminName);
  }

  /** 사진까지 지우며 되돌릴 수 없다. 학생이 먼저 지워 남겨 둔 사진도 지운다 */
  public void delete(FeedTarget target, UUID id, String adminName) {
    Written written = requireReported(target, id);
    targetRepository.delete(target, id);
    storedFileRepository.deleteForGood(id);
    finish(target, id, "DELETE", written, adminName);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(FeedTarget target, UUID id, UUID fileId) {
    requireReported(target, id);
    return fileService.getAttached(target == FeedTarget.STORY ? FilePurpose.STORY_IMAGE : FilePurpose.FEED_IMAGE, id, fileId);
  }

  private Written requireReported(FeedTarget target, UUID id) {
    return targetRepository.findWritten(target, id).filter(written -> reportRepository.exists(target, id))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // FEED_POST_HIDE, STORY_DELETE처럼 대상과 한 일을 이은 이름이다
  private void finish(FeedTarget target, UUID id, String action, Written written, String adminName) {
    reportRepository.handle(target, id, adminName);
    adminActionRepository.insert(adminName, AdminActionType.valueOf(target + "_" + action), written.studentId(), written.content());
  }
}
