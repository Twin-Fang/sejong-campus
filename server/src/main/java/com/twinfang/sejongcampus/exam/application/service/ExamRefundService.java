package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamRefundRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamRefundResponse;
import com.twinfang.sejongcampus.exam.core.ExamRefundReason;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository.Handled;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository.LatestPurchase;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository.Material;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 산 학생 한 명의 환불. 자료 삭제를 확정할 때의 환불은 ExamService가 한다. 둘이 겹치지 않게 모두 자료 행을 먼저 잠근다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ExamRefundService {

  private static final int PAGE_SIZE = 20;

  private final ExamRepository examRepository;
  private final ExamRefundRepository refundRepository;
  private final ExamRefundNotifier refundNotifier;
  private final ExamService examService;
  private final CreditService creditService;
  private final SettingService settingService;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  public void request(UUID materialId, UUID memberId, ExamRefundRequest request) {
    lock(materialId);
    LatestPurchase purchase = refundRepository.findLatestPurchase(materialId, memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (purchase.status() != null) {
      throw new CustomException(ErrorCode.EXAM_REFUND_REQUESTED);
    }
    if (purchase.refundedAt() != null) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    if (!Instant.now().isBefore(deadlineOf(purchase, settingService.getInt(SettingDefinition.EXAM_REFUND_REQUEST_DAYS)))) {
      throw new CustomException(ErrorCode.EXAM_REFUND_EXPIRED);
    }
    refundRepository.create(purchase.id(), request.reason(),
        request.reason() == ExamRefundReason.OTHER ? request.detail().strip() : null);
  }

  static Instant deadlineOf(LatestPurchase purchase, int days) {
    return purchase.createdAt().plus(Duration.ofDays(days));
  }

  @Transactional(readOnly = true)
  public Page<ExamRefundResponse> getRequests(boolean handled, int page) {
    return refundRepository.find(handled, PageRequest.of(page, PAGE_SIZE)).map(request -> new ExamRefundResponse(request,
        request.reason().getLabel(), examService.getForAdmin(request.materialId())));
  }

  public void decide(UUID id, boolean approved, String admin) {
    Material material = lock(refundRepository.findMaterialId(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)));
    Handled handled = refundRepository.handle(id, approved, admin)
        .orElseThrow(() -> new CustomException(ErrorCode.EXAM_REFUND_HANDLED));
    if (approved) {
      // 이전 서버가 삭제를 확정하며 이미 환불했을 수 있다
      examRepository.markRefunded(handled.purchaseId()).ifPresent(payment -> refund(id, material, payment));
    } else {
      refundNotifier.rejected(id, material, handled.buyerId());
    }
    adminActionRepository.insert(admin, approved ? AdminActionType.EXAM_REFUND_APPROVE : AdminActionType.EXAM_REFUND_REJECT,
        memberRepository.findById(handled.buyerId()).orElseThrow().getStudentId(),
        "%s · %s".formatted(material.courseName(), handled.reason().getLabel()));
  }

  private void refund(UUID requestId, Material material, ExamPayment payment) {
    // 환불받은 학생의 좋아요는 보상과 함께 없앤다
    examRepository.unrate(material.id(), payment.buyerId(), false);
    refundNotifier.takenBack(requestId.toString(), material, creditService.refundExam(material.sellerId(), List.of(payment),
        material.courseName(), ExamService.likeRewardPrefix(material.id()) + payment.buyerId(), null));
    refundNotifier.approved(requestId, material, payment);
  }

  private Material lock(UUID materialId) {
    return examRepository.findForUpdate(materialId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
