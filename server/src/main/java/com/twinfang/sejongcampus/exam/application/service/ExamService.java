package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.coursealias.application.service.SearchQueryService;
import com.twinfang.sejongcampus.coursereview.application.service.TakenCourseService;
import com.twinfang.sejongcampus.coursereview.application.service.TakenCourseService.Taken;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.credit.core.ExamTakeBack;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamCreateRequest;
import com.twinfang.sejongcampus.exam.application.dto.request.TakedownRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamDetailResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamDetailResponse.Refund;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamSummaryResponse;
import com.twinfang.sejongcampus.exam.application.dto.response.TakedownTargetResponse;
import com.twinfang.sejongcampus.exam.core.ExamKind;
import com.twinfang.sejongcampus.exam.core.ExamModeration;
import com.twinfang.sejongcampus.exam.core.ExamView;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository.LatestPurchase;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository.Material;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository.Reupload;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.application.service.PurchaseCodeMarker;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.member.core.SuspensionScope;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import java.io.IOException;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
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
  private final SearchQueryService searchQueryService;
  private final ExamPreviewMaker previewMaker;
  private final TakenCourseService takenCourseService;
  private final CommunityRestrictionService restrictionService;
  private final CreditService creditService;
  private final FileService fileService;
  private final SettingService settingService;
  private final MemberRepository memberRepository;
  private final SuspensionRepository suspensionRepository;
  private final AdminActionRepository adminActionRepository;
  private final ExamReuploadRepository reuploadRepository;
  private final ExamRefundRepository refundRepository;
  private final ExamRefundNotifier refundNotifier;
  private final PurchaseCodeMarker purchaseCodeMarker;
  private final ApplicationEventPublisher eventPublisher;

  public record ReuploadBlocked() {
  }

  public record Download(StoredFile file, Resource content) {
  }

  public Page<ExamSummaryResponse> getExams(ExamView view, UUID memberId, String query, ExamKind kind, int page) {
    return examRepository.find(view, memberId, searchQueryService.parse(query), kind, PageRequest.of(page, PAGE_SIZE));
  }

  @Transactional(readOnly = true)
  public ExamDetailResponse getExam(UUID id, UUID memberId) {
    Material material = find(id);
    boolean mine = memberId.equals(material.sellerId());
    boolean owned = examRepository.isOwned(id, memberId);
    // 판매를 멈췄거나 숨긴 자료는 관련된 학생에게만 보인다. 환불을 요청한 학생은 결과를 볼 수 있다
    Optional<LatestPurchase> purchase = refundRepository.findLatestPurchase(id, memberId);
    boolean requestedRefund = purchase.map(LatestPurchase::status).isPresent();
    if (!mine && !owned && !material.onSale() && !requestedRefund) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    List<FileResponse> files = getFiles(id);
    boolean readable = mine || owned && material.hiddenAt() == null;
    return new ExamDetailResponse(examRepository.getSummary(id), material.description(), mine, owned,
        examRepository.isRated(id, memberId, false), examRepository.isRated(id, memberId, true), material.hasPreview() && material.hiddenAt() == null,
        settingService.getInt(SettingDefinition.CREDIT_EXAM_PRICE), files.size(), readable ? files : List.of(),
        settingService.getInt(SettingDefinition.EXAM_REFUND_REQUEST_DAYS), purchase.map(this::toRefund).orElse(null));
  }

  private Refund toRefund(LatestPurchase purchase) {
    Instant until = ExamRefundService.deadlineOf(purchase, settingService.getInt(SettingDefinition.EXAM_REFUND_REQUEST_DAYS));
    boolean requestable = purchase.refundedAt() == null && purchase.status() == null && Instant.now().isBefore(until);
    return new Refund(requestable ? until : null, purchase.status());
  }

  public byte[] getPreview(UUID id) {
    return examRepository.findPreview(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  @Transactional(noRollbackFor = ExamReuploadException.class)
  public UUID create(UUID memberId, ExamCreateRequest request) {
    restrictionService.requireWritable(memberId);
    requireSellable(memberId);
    Taken taken = takenCourseService.require(memberId, request.courseNumber());
    takenCourseService.checkInstructor(memberId, request.courseNumber(), request.instructor());
    blockReupload(memberId, taken.name(), request.fileIds());
    StoredFile first = fileService.getMine(request.fileIds().getFirst(), memberId);
    UUID id = examRepository.create(memberId, taken.name(), taken.termName(), request,
        previewMaker.make(first.getFileType(), fileService.load(first)));
    fileService.replace(FilePurpose.EXAM_MATERIAL, id, memberId, request.fileIds());
    return id;
  }

  private void blockReupload(UUID memberId, String courseName, List<UUID> fileIds) {
    List<Reupload> reuploads = reuploadRepository.findReuploads(memberId, fileIds);
    if (reuploads.isEmpty()) {
      return;
    }
    reuploads.forEach(reupload -> reuploadRepository.createBlock(memberId, courseName, reupload));
    eventPublisher.publishEvent(new ReuploadBlocked());
    throw new ExamReuploadException();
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
  public void purchase(UUID id, UUID memberId, Integer shownPrice) {
    Material material = examRepository.findForUpdate(id).filter(Material::onSale)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (memberId.equals(material.sellerId())) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    if (examRepository.isOwned(id, memberId)) {
      throw new CustomException(ErrorCode.EXAM_ALREADY_OWNED);
    }
    examRepository.createPurchase(id, creditService.payForExam(memberId, material.sellerId(), material.courseName(), shownPrice));
  }

  // 산 학생에게는 다시 올리면 알아볼 수 있게 구매 코드를 넣어 준다
  @Transactional(readOnly = true)
  public Download getFile(UUID id, UUID fileId, UUID memberId) throws IOException {
    Material material = find(id);
    StoredFile file = fileService.getAttached(FilePurpose.EXAM_MATERIAL, id, fileId);
    Resource content = fileService.load(file);
    if (memberId.equals(material.sellerId())) {
      return new Download(file, content);
    }
    UUID purchaseId = examRepository.findPurchaseId(id, memberId).filter(found -> material.hiddenAt() == null)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    return new Download(file, new ByteArrayResource(purchaseCodeMarker.mark(file.getFileType(), content.getContentAsByteArray(), purchaseId)));
  }

  // 써 본 학생의 평가만 모이게 산 학생만 누를 수 있다
  @Transactional
  public void like(UUID id, UUID memberId) {
    Material material = rate(id, memberId, false);
    // 삭제를 확정한 자료의 보상은 이미 회수했다
    if (material.sellerId() != null && material.removedAt() == null) {
      creditService.reward(material.sellerId(), CreditHistoryType.EXAM_LIKE, likeRewardPrefix(id) + memberId, null);
    }
  }

  public void unlike(UUID id, UUID memberId) {
    examRepository.unrate(id, memberId, false);
  }

  // 올리기를 꺼리지 않게 싫어요로는 크레딧을 깎지 않는다
  @Transactional
  public void dislike(UUID id, UUID memberId) {
    rate(id, memberId, true);
  }

  public void undislike(UUID id, UUID memberId) {
    examRepository.unrate(id, memberId, true);
  }

  // 환불하는 도중에 좋아요를 눌러 회수한 보상을 다시 주지 않게 자료 행을 잠근다
  private Material rate(UUID id, UUID memberId, boolean disliked) {
    Material material = examRepository.findForUpdate(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (!examRepository.isOwned(id, memberId)) {
      throw new CustomException(ErrorCode.EXAM_NOT_OWNED);
    }
    examRepository.rate(id, memberId, disliked);
    return material;
  }

  public void report(UUID id, UUID memberId, String reason) {
    if (memberId.equals(find(id).sellerId())) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    examRepository.report(id, memberId, reason.strip());
  }

  public List<TakedownTargetResponse> findTakedownTargets(String query) {
    return SearchText.normalize(query).length() < MIN_TAKEDOWN_QUERY ? List.of()
        : examRepository.findTakedownTargets(searchQueryService.parse(query), PAGE_SIZE);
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
    return examRepository.findForAdmin(removed, PageRequest.of(page, PAGE_SIZE)).map(this::getForAdmin);
  }

  @Transactional(readOnly = true)
  public AdminExamResponse getForAdmin(UUID id) {
    Material material = find(id);
    Member seller = material.sellerId() == null ? null : memberRepository.findById(material.sellerId()).orElse(null);
    return new AdminExamResponse(examRepository.getSummary(id), material.description(), material.sellerId(),
        seller == null ? null : seller.getName() + " · " + seller.getStudentId(), material.removedAt(), material.handledBy(),
        examRepository.findTakedowns(id), examRepository.findReports(id), getFiles(id));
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
      case HIDE -> {
        examRepository.hide(id);
        record(material, admin, AdminActionType.EXAM_HIDE, material.courseName());
      }
      case RESTORE -> {
        examRepository.restore(id, admin);
        examRepository.handleRequests(id);
        record(material, admin, AdminActionType.EXAM_RESTORE, material.courseName());
      }
      case REMOVE -> remove(material, admin);
    }
  }

  private void remove(Material material, String admin) {
    examRepository.remove(material.id(), admin);
    examRepository.handleRequests(material.id());
    List<ExamPayment> refunds = examRepository.markRefunded(material.id(),
        OffsetDateTime.now().minusDays(settingService.getInt(SettingDefinition.EXAM_REFUND_DAYS)));
    // 올리기 보상은 과목마다 한 번이라, 같은 과목의 다른 자료가 남아 있으면 회수하지 않는다
    boolean keepsReward = material.sellerId() == null || examRepository.hasMaterial(material.sellerId(), material.courseNumber());
    ExamTakeBack takeBack = creditService.refundExam(material.sellerId(), refunds, material.courseName(), likeRewardPrefix(material.id()),
        keepsReward ? null : uploadRewardKey(material.courseNumber()));
    String studentId = record(material, admin, AdminActionType.EXAM_REMOVE,
        "%s · %d명에게 환불".formatted(material.courseName(), refunds.size()));
    Map<UUID, UUID> requests = refundRepository.approveRefunded(material.id(), admin);
    refunds.stream().filter(refund -> requests.containsKey(refund.buyerId()))
        .forEach(refund -> refundNotifier.approved(requests.get(refund.buyerId()), material, refund));
    if (material.sellerId() == null) {
      return;
    }
    refundNotifier.takenBack("REMOVED:" + material.id(), material, takeBack);
    int removed = examRepository.countRemoved(material.sellerId());
    if (removed >= settingService.getInt(SettingDefinition.EXAM_SUSPEND_COUNT)
        && !suspensionRepository.isExamSuspended(material.sellerId())) {
      suspensionRepository.insert(studentId, SuspensionScope.EXAM, "족보 삭제가 %d번 확정됐어요".formatted(removed), admin, null);
    }
  }

  static String likeRewardPrefix(UUID id) {
    return "like:exam:" + id + ":";
  }

  // 관리 기록을 남기고 판매자의 학번을 준다. 탈퇴했으면 비어 있다
  private String record(Material material, String admin, AdminActionType type, String detail) {
    String studentId = material.sellerId() == null ? "" : memberRepository.findById(material.sellerId()).orElseThrow().getStudentId();
    adminActionRepository.insert(admin, type, studentId, detail);
    return studentId;
  }

  private String uploadRewardKey(String courseNumber) {
    return "exam:" + courseNumber;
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
}
