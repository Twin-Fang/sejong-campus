package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubPaymentRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventApplicationsResponse.Applicant;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventFormResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventPaymentResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.PastEventFormResponse;
import com.twinfang.sejongcampus.club.core.ClubApplicantState;
import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitQuestionKind;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventForm;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventPayment;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventPaymentRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.AttendeeRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.EventRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.PastForm;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 행사를 여는 동아리의 운영진이 신청서와 참가비를 확인한다. 초대받은 동아리의 운영진은 볼 수 없다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubEventReviewService {

  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm").withZone(ClubTimes.SEOUL);
  private static final int PAST_FORMS = 20;

  private final ClubAccess clubAccess;
  private final ClubEventService eventService;
  private final ClubEventForms eventForms;
  private final ClubEventRepository eventRepository;
  private final ClubEventApplicationRepository applicationRepository;
  private final ClubEventPaymentRepository paymentRepository;
  private final MemberRepository memberRepository;

  @Transactional(readOnly = true)
  public List<PastEventFormResponse> getPastForms(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getPastForms(clubId);
  }

  @Transactional(readOnly = true)
  public ClubEventApplicationsResponse getApplications(UUID clubId, UUID eventId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getApplications(clubId, eventId);
  }

  @Transactional(readOnly = true)
  public ClubCsv download(UUID clubId, UUID eventId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return download(clubId, eventId);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID clubId, UUID eventId, UUID id, UUID fileId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getFile(clubId, eventId, id, fileId);
  }

  public void changePayment(UUID clubId, UUID eventId, UUID id, UUID managerId, ClubPaymentRequest request) {
    clubAccess.requireManager(clubId, managerId);
    changePayment(clubId, eventId, id, request);
  }

  public void cancel(UUID clubId, UUID eventId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    cancel(clubId, eventId, id);
  }

  public ClubRemindedResponse remindFee(UUID clubId, UUID eventId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return remindFee(clubId, eventId);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  List<PastEventFormResponse> getPastForms(UUID clubId) {
    List<PastForm> events = eventRepository.findPastForms(clubId, PAST_FORMS);
    Map<UUID, ClubEventFormResponse> forms = eventForms.find(events.stream().map(PastForm::id).toList());
    return events.stream().map(it -> new PastEventFormResponse(it.id(), it.name(), it.startsAt(), forms.get(it.id()).questions())).toList();
  }

  ClubEventApplicationsResponse getApplications(UUID clubId, UUID eventId) {
    EventRow event = eventService.getHosted(clubId, eventId);
    ClubEventForm form = eventForms.get(eventId);
    List<AttendeeRow> people = eventRepository.findPeople(eventId, clubId);
    List<Applicant> applicants = findApplicants(eventId, people);
    long collected = applicants.stream().map(Applicant::payment).filter(it -> it != null && it.status() == ClubPaymentStatus.PAID)
        .mapToLong(ClubEventPaymentResponse::amount).sum();
    int unanswered = (int) people.stream().filter(it -> it.clubId().equals(clubId) && it.attending() == null).count();
    return new ClubEventApplicationsResponse(eventId, event.name(), event.canceled(), event.isAnswerOpen(), ClubEventFormResponse.of(form),
        collected, unanswered, event.remindedOn(), form.getFeeRemindedOn(), applicants);
  }

  ClubCsv download(UUID clubId, UUID eventId) {
    EventRow event = eventService.getHosted(clubId, eventId);
    ClubEventForm form = eventForms.get(eventId);
    List<Applicant> applicants = findApplicants(eventId, eventRepository.findPeople(eventId, clubId));
    List<String> header = Stream.of(Stream.of("번호", "학번", "이름", "학과", "학년", "동아리", "신청한 때", "신청 상태"),
        form.hasFee() ? Stream.of("참가비", "참가비 상태", "확인한 때", "다시 올려야 하는 까닭", "송금 캡처") : Stream.<String>empty(),
        form.getQuestions().stream().map(RecruitQuestion::content)).flatMap(Function.identity()).toList();
    return ClubCsv.of("%s_참석_신청서_%s.csv".formatted(event.name().replaceAll("[\\\\/:*?\"<>|]", " ").strip(), LocalDate.now(ClubTimes.SEOUL)), header,
        IntStream.range(0, applicants.size()).mapToObj(index -> toRow(index + 1, form, applicants.get(index))).toList());
  }

  StoredFile getFile(UUID clubId, UUID eventId, UUID id, UUID fileId) {
    eventService.getHosted(clubId, eventId);
    if (applicationRepository.findById(id).filter(it -> it.getEventId().equals(eventId)).isEmpty()) {
      findPayment(eventId, id);
    }
    return eventForms.getFile(id, fileId);
  }

  /** 신청한 사람의 학번을 준다. 탈퇴했으면 비어 있다. 되돌릴 때는 알리지 않는다 */
  String changePayment(UUID clubId, UUID eventId, UUID id, ClubPaymentRequest request) {
    EventRow event = eventService.lockHosted(clubId, eventId);
    ClubEventPayment payment = findPayment(eventId, id);
    if (request.status() == ClubPaymentStatus.WAITING) {
      if (payment.isPaid()) {
        payment.await(eventForms.findReceipts(List.of(payment)).containsKey(id));
      }
      return studentIdOf(payment.getMemberId());
    }
    if (payment.getStatus() == request.status()) {
      return studentIdOf(payment.getMemberId());
    }
    if (request.status() == ClubPaymentStatus.PAID) {
      payment.confirm();
      notify(clubId, eventId, payment.getMemberId(), "에서 참가비를 확인했어요", event.name());
      return studentIdOf(payment.getMemberId());
    }
    // 동아리에서 나갔거나 취소했거나 탈퇴한 사람은 다시 올릴 수 없다
    boolean reachable = payment.getStatus() == ClubPaymentStatus.WAITING && !event.canceled() && applicationRepository.existsById(id)
        && eventRepository.findPeople(eventId, clubId).stream().anyMatch(it -> it.memberId().equals(payment.getMemberId()));
    if (!reachable) {
      throw new CustomException(ErrorCode.CLUB_EVENT_RECEIPT_NOT_WAITING);
    }
    payment.askAgain(request.reason().strip());
    notify(clubId, eventId, payment.getMemberId(), "에 송금 캡처를 다시 올려 주세요", event.name() + " · " + payment.getReason());
    return studentIdOf(payment.getMemberId());
  }

  /** 이미 낸 참가비의 기록과 캡처는 남는다 */
  String cancel(UUID clubId, UUID eventId, UUID id) {
    EventRow event = eventService.lockHosted(clubId, eventId);
    ClubEventApplication application = applicationRepository.findById(id).filter(it -> it.getEventId().equals(eventId)).orElseThrow(this::notFound);
    eventForms.deleteApplication(application);
    notify(clubId, eventId, application.getMemberId(), "에서 참석 신청을 취소했어요", event.name());
    return studentIdOf(application.getMemberId());
  }

  /** 함께하는 모든 동아리에서 아직 내지 않은 사람에게 하루 한 번 다시 알린다 */
  ClubRemindedResponse remindFee(UUID clubId, UUID eventId) {
    EventRow event = eventService.lockHosted(clubId, eventId);
    eventService.requireNotCanceled(event);
    ClubEventForm form = eventForms.get(eventId);
    LocalDate today = LocalDate.now(ClubTimes.SEOUL);
    if (today.equals(form.getFeeRemindedOn())) {
      throw new CustomException(ErrorCode.CLUB_ALREADY_REMINDED);
    }
    List<UUID> unpaid = paymentRepository.findByEventIdOrderByNameAscId(eventId).stream()
        .filter(it -> it.getStatus() == ClubPaymentStatus.UNPAID || it.getStatus() == ClubPaymentStatus.AGAIN)
        .map(ClubEventPayment::getMemberId).filter(Objects::nonNull).toList();
    Map<UUID, List<UUID>> receivers = eventRepository.findPeople(eventId, clubId).stream().filter(it -> unpaid.contains(it.memberId()))
        .collect(Collectors.groupingBy(AttendeeRow::clubId, Collectors.mapping(AttendeeRow::memberId, Collectors.toList())));
    if (!receivers.isEmpty()) {
      form.markFeeReminded(today);
      String title = eventService.findHost(eventId).name() + " 행사의 참가비를 보내 주세요";
      String body = "%s · %,d원 · %s까지".formatted(event.name(), form.getFeeAmount(), ClubTimes.format(form.getFeeUntil()));
      receivers.forEach((receiverClubId, memberIds) ->
          eventService.publish(memberIds, receiverClubId, eventId, "CLUB_EVENT_FEE_REMIND:" + eventId + ":" + today, title, body));
    }
    return new ClubRemindedResponse(receivers.values().stream().mapToInt(List::size).sum());
  }

  // 자기 동아리의 화면을 연다. 동아리에서 나간 사람은 열 화면이 없어 알리지 않는다
  private void notify(UUID clubId, UUID eventId, UUID memberId, String title, String body) {
    eventRepository.findPeople(eventId, clubId).stream().filter(it -> it.memberId().equals(memberId))
        .forEach(it -> eventService.publish(List.of(memberId), it.clubId(), eventId, "CLUB_EVENT_FEE:" + UUID.randomUUID(),
            eventService.findHost(eventId).name() + title, body));
  }

  private List<Applicant> findApplicants(UUID eventId, List<AttendeeRow> people) {
    List<ClubEventApplication> applications = applicationRepository.findByEventIdOrderBySubmittedAtDescId(eventId);
    List<ClubEventPayment> payments = paymentRepository.findByEventIdOrderByNameAscId(eventId);
    Map<UUID, ClubEventPayment> paymentsById = payments.stream().collect(Collectors.toMap(ClubEventPayment::getId, Function.identity()));
    Map<UUID, UUID> receipts = eventForms.findReceipts(payments);
    Map<UUID, String> clubNames = people.stream().collect(Collectors.toMap(AttendeeRow::memberId, AttendeeRow::clubName));
    Map<UUID, Member> members = memberRepository.findAllById(Stream.concat(applications.stream().map(ClubEventApplication::getMemberId),
        payments.stream().map(ClubEventPayment::getMemberId)).filter(Objects::nonNull).distinct().toList()).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
    List<UUID> applied = applications.stream().map(ClubEventApplication::getId).toList();
    return Stream.concat(applications.stream().map(it -> toApplicant(it, paymentsById.get(it.getId()), members.get(it.getMemberId()), clubNames, receipts)),
        payments.stream().filter(it -> !applied.contains(it.getId()))
            .map(it -> toApplicant(null, it, it.getMemberId() == null ? null : members.get(it.getMemberId()), clubNames, receipts))).toList();
  }

  private Applicant toApplicant(ClubEventApplication application, ClubEventPayment payment, Member member, Map<UUID, String> clubNames,
      Map<UUID, UUID> receipts) {
    ClubEventPaymentResponse paid = payment == null ? null : ClubEventPaymentResponse.of(payment, receipts.get(payment.getId()));
    if (member == null) {
      return new Applicant(payment.getId(), ClubApplicantState.WITHDRAWN, payment.getName(), null, null, null, null, null, null, null, List.of(), paid);
    }
    String clubName = clubNames.get(member.getId());
    ClubApplicantState state = application == null ? ClubApplicantState.CANCELED : clubName == null ? ClubApplicantState.LEFT : ClubApplicantState.ACTIVE;
    return new Applicant(application == null ? payment.getId() : application.getId(), state, member.getName(), member.getStudentId(), member.getMajor(),
        member.getGrade(), member.getAvatar(), member.getPhotoUrl(), clubName, application == null ? null : application.getSubmittedAt(),
        application == null ? List.of() : application.getAnswers(), paid);
  }

  private List<String> toRow(int number, ClubEventForm form, Applicant applicant) {
    Map<UUID, List<String>> answers = applicant.answers().stream().collect(Collectors.toMap(RecruitAnswer::questionId, RecruitAnswer::values));
    ClubEventPaymentResponse payment = applicant.payment();
    Stream<String> fee = !form.hasFee() ? Stream.empty() : payment == null ? Stream.of("", "", "", "", "")
        : Stream.of(String.valueOf(payment.amount()), payment.status().getLabel(), payment.confirmedAt() == null ? "" : TIME.format(payment.confirmedAt()),
            payment.reason(), payment.receiptId() == null ? "없음" : "있음");
    return Stream.of(
        Stream.of(String.valueOf(number), applicant.studentId(), applicant.name(), applicant.major(), applicant.grade(), applicant.clubName(),
            applicant.submittedAt() == null ? "" : TIME.format(applicant.submittedAt()), applicant.state().getLabel()),
        fee,
        form.getQuestions().stream().map(question -> toCell(question, answers.getOrDefault(question.id(), List.of())))).flatMap(Function.identity()).toList();
  }

  private String toCell(RecruitQuestion question, List<String> values) {
    return question.kind() == RecruitQuestionKind.PHOTO ? values.isEmpty() ? "" : "사진 있음" : String.join(", ", values);
  }

  private ClubEventPayment findPayment(UUID eventId, UUID id) {
    return paymentRepository.findById(id).filter(it -> it.getEventId().equals(eventId)).orElseThrow(this::notFound);
  }

  String studentIdOf(UUID memberId) {
    return memberId == null ? "" : memberRepository.findById(memberId).orElseThrow(this::notFound).getStudentId();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
