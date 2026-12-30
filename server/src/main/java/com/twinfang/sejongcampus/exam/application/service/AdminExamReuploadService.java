package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamBlockResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamSimilarityResponse;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 다시 올리려다 막힌 기록과 내용이 비슷한 족보를 관리자가 보고 처리한다. 삭제는 ExamService의 삭제 확정을 쓴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminExamReuploadService {

  private static final int PAGE_SIZE = 20;

  private final ExamReuploadRepository reuploadRepository;
  private final ExamService examService;
  private final AdminActionRepository adminActionRepository;
  private final FileService fileService;
  private final ExamPreviewMaker previewMaker;

  @Transactional(readOnly = true)
  public Page<ExamBlockResponse> getBlocks(boolean handled, int page) {
    return reuploadRepository.findBlocks(handled, PageRequest.of(page, PAGE_SIZE))
        .map(block -> new ExamBlockResponse(block, block.sourceId() == null ? null : examService.getForAdmin(block.sourceId())));
  }

  public void handleBlock(UUID id, boolean allowed, String admin) {
    var handled = reuploadRepository.handleBlock(id, allowed, admin).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    adminActionRepository.insert(admin, allowed ? AdminActionType.EXAM_BLOCK_ALLOW : AdminActionType.EXAM_BLOCK_KEEP, handled.getKey(), handled.getValue());
  }

  @Transactional(readOnly = true)
  public Page<ExamSimilarityResponse> getSimilarities(int page) {
    return reuploadRepository.findSimilarities(PageRequest.of(page, PAGE_SIZE)).map(it -> new ExamSimilarityResponse(it,
        examService.getForAdmin(it.materialId()), examService.getForAdmin(it.sourceId())));
  }

  /** 나란히 볼 쪽 하나를 그린다 */
  @Transactional(readOnly = true)
  public byte[] getPage(UUID materialId, UUID fileId, int page) throws IOException {
    StoredFile file = examService.getFileForAdmin(materialId, fileId);
    return previewMaker.drawPage(file.getFileType(), fileService.load(file).getFile(), page);
  }

  public void dismissSimilarity(UUID id, String admin) {
    UUID materialId = reuploadRepository.dismissSimilarity(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    AdminExamResponse material = examService.getForAdmin(materialId);
    adminActionRepository.insert(admin, AdminActionType.EXAM_SIMILAR_DISMISS, material.exam().courseName());
  }
}
