package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.coursereview.application.service.TakenCourseService;
import com.twinfang.sejongcampus.coursereview.application.service.TakenCourseService.Taken;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamCreateRequest;
import com.twinfang.sejongcampus.exam.application.dto.request.TakedownRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamDetailResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamSummaryResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.TakedownTargetResponse;
import com.twinfang.sejongcampus.exam.core.ExamKind;
import com.twinfang.sejongcampus.exam.core.ExamModeration;
import com.twinfang.sejongcampus.exam.core.ExamView;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository.Material;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.member.core.SuspensionScope;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import java.time.Duration;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ExamService {

  private static final int PAGE_SIZE = 20;
  private static final int MIN_TAKEDOWN_QUERY = 2;
  private static final int TAKEDOWNS_PER_DAY = 5;

  private final ExamRepository examRepository;
  private final ExamPreviewMaker previewMaker;
  private final TakenCourseService takenCourseService;
  private final CommunityRestrictionService restrictionService;
  private final CreditService creditService;
  private final FileService fileService;
  private final SettingService settingService;
  private final MemberRepository memberRepository;
  private final SuspensionRepository suspensionRepository;
  private final AdminActionRepository adminActionRepository;

  public Page<ExamSummaryResponse> getExams(ExamView view, UUID memberId, String query, ExamKind kind, int page) {
    return examRepository.find(view, memberId, normalize(query), kind, PageRequest.of(page, PAGE_SIZE));
  }

  @Transactional(readOnly = true)
  public ExamDetailResponse getExam(UUID id, UUID memberId) {
    Material material = find(id);
    boolean mine = memberId.equals(material.sellerId());
    boolean owned = examRepository.isOwned(id, memberId);
    // 판매를 멈췄거나 숨긴 자료는 관련된 학생에게만 보인다
    if (!mine && !owned && !material.onSale()) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    List<FileResponse> files = getFiles(id);
    boolean readable = mine || owned && material.hiddenAt() == null;
    return new ExamDetailResponse(examRepository.getSummary(id), material.description(), mine, owned,
        examRepository.isLiked(id, memberId), material.hasPreview() && material.hiddenAt() == null,
        settingService.getInt(SettingDefinition.CREDIT_EXAM_PRICE), files.size(), readable ? files : List.of());
  }

  public byte[] getPreview(UUID id) {
    return examRepository.findPreview(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  @Transactional
  public UUID create(UUID memberId, ExamCreateRequest request) {
    restrictionService.requireWritable(memberId);
    requireSellable(memberId);
    Taken taken = takenCourseService.require(memberId, request.courseNumber());
    takenCourseService.checkInstructor(memberId, request.courseNumber(), request.instructor());
    StoredFile first = fileService.getMine(request.fileIds().getFirst(), memberId);
    UUID id = examRepository.create(memberId, taken.name(), taken.termName(), request,
        previewMaker.make(first.getFileType(), fileService.load(first)));
    fileService.replace(FilePurpose.EXAM_MATERIAL, id, memberId, request.fileIds());
    return id;
  }

  @Transactional
  public void setOnSale(UUID id, UUID memberId, boolean onSale) {
    if (!memberId.equals(find(id).sellerId())) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
    if (onSale) {
      requireSellable(memberId);
    }
    examRepository.setOnSale(id, onSale);
  }

  // 차감, 구매 기록, 판매자 적립이 모두 되거나 모두 되지 않는다
  @Transactional
  public void purchase(UUID id, UUID memberId) {
    Material material = examRepository.findForUpdate(id).filter(Material::onSale)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (memberId.equals(material.sellerId())) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    if (examRepository.isOwned(id, memberId)) {
      throw new CustomException(ErrorCode.EXAM_ALREADY_OWNED);
    }
    examRepository.createPurchase(id, creditService.payForExam(memberId, material.sellerId(), material.courseName()));
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID id, UUID fileId, UUID memberId) {
    Material material = find(id);
    if (!memberId.equals(material.sellerId()) && (material.hiddenAt() != null || !examRepository.isOwned(id, memberId))) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    return fileService.getAttached(FilePurpose.EXAM_MATERIAL, id, fileId);
  }

  // 써 본 학생의 평가만 모이게 산 학생만 누를 수 있다
  @Transactional
  public void like(UUID id, UUID memberId) {
    Material material = find(id);
    if (!examRepository.isOwned(id, memberId)) {
      throw new CustomException(ErrorCode.EXAM_NOT_OWNED);
    }
    if (examRepository.like(id, memberId) && material.sellerId() != null) {
      creditService.reward(material.sellerId(), CreditHistoryType.LIKE, "like:exam:" + id + ":" + memberId, null);
    }
  }

  public void unlike(UUID id, UUID memberId) {
    examRepository.unlike(id, memberId);
  }

  public void report(UUID id, UUID memberId, String reason) {
    if (memberId.equals(find(id).sellerId())) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    examRepository.report(id, memberId, reason.strip());
  }

  public List<TakedownTargetResponse> findTakedownTargets(String query) {
    String normalized = normalize(query);
    return normalized.length() < MIN_TAKEDOWN_QUERY ? List.of() : examRepository.findTakedownTargets(normalized, PAGE_SIZE);
  }

  // 저작권자가 기다리지 않게 요청을 받으면 바로 숨기고, 관리자가 나중에 확인한다
  @Transactional
  public void requestTakedown(TakedownRequest request, String address) {
    find(request.materialId());
    if (examRepository.countTakedownsSince(address, OffsetDateTime.now().minus(Duration.ofDays(1))) >= TAKEDOWNS_PER_DAY) {
      throw new CustomException(ErrorCode.TOO_MANY_TAKEDOWNS);
    }
    examRepository.createTakedown(request, address);
    examRepository.hide(request.materialId());
  }

  @Transactional(readOnly = true)
  public Page<AdminExamResponse> getForAdmin(boolean removed, int page) {
    return examRepository.findForAdmin(removed, PageRequest.of(page, PAGE_SIZE)).map(id -> {
      Material material = find(id);
      Member seller = material.sellerId() == null ? null : memberRepository.findById(material.sellerId()).orElse(null);
      return new AdminExamResponse(examRepository.getSummary(id), material.description(), material.sellerId(),
          seller == null ? null : seller.getName() + " · " + seller.getStudentId(), material.removedAt(), material.handledBy(),
          examRepository.findTakedowns(id), examRepository.findReportReasons(id), getFiles(id));
    });
  }

  @Transactional(readOnly = true)
  public StoredFile getFileForAdmin(UUID id, UUID fileId) {
    return fileService.getAttached(FilePurpose.EXAM_MATERIAL, id, fileId);
  }

  @Transactional
  public void moderate(UUID id, ExamModeration action, String admin) {
    Material material = examRepository.findForUpdate(id)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (material.removedAt() != null) {
      throw new CustomException(ErrorCode.EXAM_ALREADY_REMOVED);
    }
    switch (action) {
      case HIDE -> examRepository.hide(id);
      case RESTORE -> {
        examRepository.restore(id, admin);
        examRepository.handleRequests(id);
      }
      case REMOVE -> remove(material, admin);
    }
  }

  private void remove(Material material, String admin) {
    examRepository.remove(material.id(), admin);
    examRepository.handleRequests(material.id());
    List<ExamPayment> refunds = examRepository.markRefunded(material.id(),
        OffsetDateTime.now().minusDays(settingService.getInt(SettingDefinition.EXAM_REFUND_DAYS)));
    creditService.refundExam(material.sellerId(), refunds, material.courseName());
    if (material.sellerId() == null) {
      return;
    }
    String studentId = memberRepository.findById(material.sellerId()).orElseThrow().getStudentId();
    adminActionRepository.insert(admin, AdminActionType.EXAM_REMOVE, studentId,
        "%s · %d명에게 환불".formatted(material.courseName(), refunds.size()));
    int removed = examRepository.countRemoved(material.sellerId());
    if (removed >= settingService.getInt(SettingDefinition.EXAM_SUSPEND_COUNT)
        && !suspensionRepository.isExamSuspended(material.sellerId())) {
      suspensionRepository.insert(studentId, SuspensionScope.EXAM, "족보 삭제가 %d번 확정됐어요".formatted(removed), admin, null);
    }
  }

  private void requireSellable(UUID memberId) {
    if (suspensionRepository.isExamSuspended(memberId)) {
      throw new CustomException(ErrorCode.EXAM_SALE_SUSPENDED);
    }
  }

  private List<FileResponse> getFiles(UUID id) {
    return fileService.findByTargets(FilePurpose.EXAM_MATERIAL, List.of(id)).getOrDefault(id, List.of());
  }

  private Material find(UUID id) {
    return examRepository.findById(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private String normalize(String query) {
    return query.replaceAll("\\s", "").toLowerCase(Locale.ROOT);
  }
}
