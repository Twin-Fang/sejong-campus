package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventApplicationRequest;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventForm;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventPayment;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventPaymentRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 부원이 행사에 내는 참석 신청서. 신청하면 참석한다고 답한 것과 같다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubEventApplicationService {

  private final ClubEventService eventService;
  private final ClubEventForms eventForms;
  private final ClubEventRepository eventRepository;
  private final ClubEventApplicationRepository applicationRepository;
  private final ClubEventPaymentRepository paymentRepository;
  private final MemberRepository memberRepository;

  public void apply(UUID clubId, UUID eventId, UUID memberId, ClubEventApplicationRequest request) {
    eventService.requireAnswerOpen(eventService.lockJoined(clubId, eventId, memberId));
    ClubEventForm form = eventForms.get(eventId);
    if (applicationRepository.findByEventIdAndMemberId(eventId, memberId).isPresent()) {
      throw new CustomException(ErrorCode.CLUB_EVENT_ALREADY_APPLIED);
    }
    List<RecruitAnswer> answers = RecruitAnswers.check(form.getQuestions(), request.toAnswers());
    // 참가비를 낸 뒤 운영진이 취소했던 사람은 남은 기록을 이어 쓴다
    Optional<ClubEventPayment> kept = paymentRepository.findByEventIdAndMemberId(eventId, memberId);
    UUID id = kept.map(ClubEventPayment::getId).orElseGet(UUID::randomUUID);
    applicationRepository.save(new ClubEventApplication(id, eventId, memberId, answers));
    eventForms.attachPhotos(id, memberId, form.getQuestions(), answers);
    if (form.hasFee()) {
      ClubEventPayment payment = kept.orElseGet(() -> paymentRepository.save(new ClubEventPayment(id, eventId, memberId,
          memberRepository.findById(memberId).orElseThrow(this::notFound).getName(), form.getFeeAmount())));
      attachReceipt(form, payment, request.receiptId());
    }
    eventRepository.answer(eventId, memberId, true);
  }

  public void edit(UUID clubId, UUID eventId, UUID memberId, ClubEventApplicationRequest request) {
    eventService.requireAnswerOpen(eventService.lockJoined(clubId, eventId, memberId));
    ClubEventForm form = eventForms.get(eventId);
    ClubEventApplication application = find(eventId, memberId);
    List<RecruitAnswer> answers = RecruitAnswers.check(form.getQuestions(), request.toAnswers());
    eventForms.attachPhotos(application.getId(), memberId, form.getQuestions(), answers);
    application.changeAnswers(answers);
    paymentRepository.findById(application.getId()).ifPresent(payment -> attachReceipt(form, payment, request.receiptId()));
  }

  /** 답하는 기한이 지나도 올릴 수 있다 */
  public void changeReceipt(UUID clubId, UUID eventId, UUID memberId, UUID receiptId) {
    eventService.requireNotCanceled(eventService.lockJoined(clubId, eventId, memberId));
    ClubEventPayment payment = paymentRepository.findById(find(eventId, memberId).getId()).orElseThrow(this::notFound);
    if (payment.isPaid() || !eventForms.get(eventId).isFeeReceipt()) {
      throw new CustomException(ErrorCode.CLUB_EVENT_RECEIPT_CLOSED);
    }
    eventForms.attachReceipt(payment, receiptId);
  }

  /** 낸 참가비는 운영진이 돌려줘야 하므로 스스로 취소할 수 없다 */
  public void cancel(UUID clubId, UUID eventId, UUID memberId) {
    eventService.requireAnswerOpen(eventService.lockJoined(clubId, eventId, memberId));
    ClubEventApplication application = find(eventId, memberId);
    if (paymentRepository.findById(application.getId()).filter(ClubEventPayment::isPaid).isPresent()) {
      throw new CustomException(ErrorCode.CLUB_EVENT_FEE_PAID);
    }
    eventForms.deleteApplication(application);
  }

  private void attachReceipt(ClubEventForm form, ClubEventPayment payment, UUID receiptId) {
    if (form.isFeeReceipt()) {
      eventForms.attachReceipt(payment, receiptId);
    }
  }

  private ClubEventApplication find(UUID eventId, UUID memberId) {
    return applicationRepository.findByEventIdAndMemberId(eventId, memberId).orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
