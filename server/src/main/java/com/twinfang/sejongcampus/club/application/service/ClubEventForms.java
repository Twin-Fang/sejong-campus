package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventFormRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventFormResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventPaymentResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse.Review;
import com.twinfang.sejongcampus.club.application.dto.response.MyEventApplicationResponse;
import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitQuestionKind;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventForm;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventPayment;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventFormRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventPaymentRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 행사의 참석 신청서와 거기에 붙은 송금 캡처, 사진. 권한과 잠금은 부르는 쪽이 맡는다 */
@Component
@RequiredArgsConstructor
class ClubEventForms {

  private final ClubEventRepository eventRepository;
  private final ClubEventFormRepository formRepository;
  private final ClubEventApplicationRepository applicationRepository;
  private final ClubEventPaymentRepository paymentRepository;
  private final FileService fileService;

  void create(UUID eventId, ClubEventFormRequest request) {
    if (request == null) {
      return;
    }
    requireUpcoming(request, null);
    formRepository.save(new ClubEventForm(eventId, request));
  }

  /** 신청한 사람이 있으면 질문과 참가비 금액은 바꿀 수 없다. request가 null이면 신청서로 받지 않는다 */
  void change(UUID eventId, ClubEventFormRequest request) {
    ClubEventForm form = formRepository.findById(eventId).orElse(null);
    if (form == null) {
      // 참석한다고 답한 사람은 신청서를 쓰지 않은 채로 남게 된다
      if (request != null && eventRepository.hasAttending(eventId)) {
        throw new CustomException(ErrorCode.CLUB_EVENT_ANSWERED);
      }
      create(eventId, request);
      return;
    }
    if (isLocked(form, request) && hasApplicants(eventId)) {
      throw new CustomException(ErrorCode.CLUB_EVENT_APPLIED);
    }
    if (request == null) {
      formRepository.delete(form);
      return;
    }
    requireUpcoming(request, form);
    form.update(request);
  }

  boolean exists(UUID eventId) {
    return formRepository.existsById(eventId);
  }

  ClubEventForm get(UUID eventId) {
    return formRepository.findById(eventId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  Map<UUID, ClubEventFormResponse> find(Collection<UUID> eventIds) {
    return formRepository.findAllById(eventIds).stream().collect(Collectors.toMap(ClubEventForm::getEventId, ClubEventFormResponse::of));
  }

  Map<UUID, MyEventApplicationResponse> findMine(Collection<UUID> eventIds, UUID memberId) {
    Map<UUID, ClubEventApplication> applications = applicationRepository.findByEventIdInAndMemberId(eventIds, memberId).stream()
        .collect(Collectors.toMap(ClubEventApplication::getEventId, Function.identity()));
    Map<UUID, ClubEventPayment> payments = paymentRepository.findByEventIdInAndMemberId(eventIds, memberId).stream()
        .collect(Collectors.toMap(ClubEventPayment::getEventId, Function.identity()));
    Map<UUID, UUID> receipts = findReceipts(payments.values());
    return Stream.concat(applications.keySet().stream(), payments.keySet().stream()).distinct().collect(Collectors.toMap(Function.identity(), eventId -> {
      ClubEventApplication application = applications.get(eventId);
      ClubEventPayment payment = payments.get(eventId);
      return new MyEventApplicationResponse(application == null ? null : application.getSubmittedAt(),
          application == null ? List.of() : application.getAnswers(),
          payment == null ? null : ClubEventPaymentResponse.of(payment, receipts.get(payment.getId())));
    }));
  }

  Review review(UUID eventId) {
    return new Review(applicationRepository.countByEventId(eventId), paymentRepository.countByEventIdAndStatus(eventId, ClubPaymentStatus.WAITING),
        hasApplicants(eventId));
  }

  /** 참가비 기록마다 송금 캡처의 파일 id. 올리지 않았으면 없다 */
  Map<UUID, UUID> findReceipts(Collection<ClubEventPayment> payments) {
    return fileService.findByTargets(FilePurpose.CLUB_EVENT_RECEIPT, payments.stream().map(ClubEventPayment::getId).toList()).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue().getFirst().id()));
  }

  /** 올린 회원의 파일인지 확인하고 사진의 답을 신청에 붙인다. 답에서 빠진 사진은 지운다 */
  void attachPhotos(UUID id, UUID memberId, List<RecruitQuestion> questions, List<RecruitAnswer> answers) {
    Set<UUID> photoQuestions = questions.stream().filter(it -> it.kind() == RecruitQuestionKind.PHOTO).map(RecruitQuestion::id).collect(Collectors.toSet());
    fileService.replace(FilePurpose.CLUB_EVENT_PHOTO, id, memberId,
        answers.stream().filter(it -> photoQuestions.contains(it.questionId())).map(it -> toFileId(it.values().getFirst())).toList());
  }

  /** 캡처가 달라졌을 때만 확인하기 전으로 돌린다. 이미 확인한 참가비는 그대로 둔다 */
  void attachReceipt(ClubEventPayment payment, UUID receiptId) {
    if (payment.isPaid() || Objects.equals(findReceipts(List.of(payment)).get(payment.getId()), receiptId)) {
      return;
    }
    fileService.replace(FilePurpose.CLUB_EVENT_RECEIPT, payment.getId(), payment.getMemberId(), Stream.ofNullable(receiptId).toList());
    payment.await(receiptId != null);
  }

  /** 답과 사진을 지운다. 낸 참가비의 기록과 캡처는 남긴다 */
  void deleteApplication(ClubEventApplication application) {
    paymentRepository.findById(application.getId()).filter(payment -> !payment.isPaid()).ifPresent(payment -> {
      fileService.deleteAll(FilePurpose.CLUB_EVENT_RECEIPT, payment.getId(), false);
      paymentRepository.delete(payment);
    });
    fileService.deleteAll(FilePurpose.CLUB_EVENT_PHOTO, application.getId(), false);
    applicationRepository.delete(application);
    eventRepository.deleteAnswer(application.getEventId(), application.getMemberId());
  }

  /** 행사를 지우기 전에 붙은 파일을 모두 지운다 */
  void deleteFiles(UUID eventId) {
    applicationRepository.findByEventIdOrderBySubmittedAtDescId(eventId)
        .forEach(it -> fileService.deleteAll(FilePurpose.CLUB_EVENT_PHOTO, it.getId(), false));
    paymentRepository.findByEventIdOrderByNameAscId(eventId)
        .forEach(it -> fileService.deleteAll(FilePurpose.CLUB_EVENT_RECEIPT, it.getId(), false));
  }

  /** 신청에 붙은 송금 캡처나 사진 */
  StoredFile getFile(UUID id, UUID fileId) {
    boolean receipt = fileService.findByTargets(FilePurpose.CLUB_EVENT_RECEIPT, List.of(id)).getOrDefault(id, List.of()).stream()
        .map(FileResponse::id).anyMatch(fileId::equals);
    return fileService.getAttached(receipt ? FilePurpose.CLUB_EVENT_RECEIPT : FilePurpose.CLUB_EVENT_PHOTO, id, fileId);
  }

  private boolean isLocked(ClubEventForm form, ClubEventFormRequest request) {
    Integer amount = request == null || request.fee() == null ? null : request.fee().amount();
    return request == null || !Objects.equals(amount, form.getFeeAmount()) || !RecruitQuestion.isSame(request.toQuestions(), form.getQuestions());
  }

  private boolean hasApplicants(UUID eventId) {
    return applicationRepository.existsByEventId(eventId) || paymentRepository.existsByEventId(eventId);
  }

  private void requireUpcoming(ClubEventFormRequest request, ClubEventForm saved) {
    if (request.fee() != null) {
      ClubTimes.requireUpcoming(request.fee().until(), saved == null ? null : saved.getFeeUntil());
    }
  }

  private UUID toFileId(String value) {
    try {
      return UUID.fromString(value);
    } catch (IllegalArgumentException e) {
      throw new CustomException(ErrorCode.FILE_NOT_USABLE);
    }
  }
}
