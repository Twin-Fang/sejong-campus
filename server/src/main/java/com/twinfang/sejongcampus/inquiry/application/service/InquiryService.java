package com.twinfang.sejongcampus.inquiry.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryResponse;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import com.twinfang.sejongcampus.inquiry.infrastructure.entity.Inquiry;
import com.twinfang.sejongcampus.inquiry.infrastructure.repository.InquiryRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 보내고 다시 보는 내 문의. 다른 학생의 것은 없는 것과 똑같이 답한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class InquiryService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int MAX_PER_DAY = 10;
  private static final Duration SAME_REQUEST = Duration.ofMinutes(10);

  private final InquiryRepository inquiryRepository;
  private final InquiryImages inquiryImages;
  private final NotificationRepository notificationRepository;
  private final ApplicationEventPublisher eventPublisher;

  public InquiryResponse create(UUID memberId, InquiryRequest request) {
    inquiryRepository.lockMember(memberId).orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
    Optional<InquiryResponse> sent = findSent(memberId, request);
    if (sent.isPresent()) {
      return sent.get();
    }
    Instant today = LocalDate.now(SEOUL).atStartOfDay(SEOUL).toInstant();
    if (inquiryRepository.countByMemberIdAndCreatedAtGreaterThanEqual(memberId, today) >= MAX_PER_DAY) {
      throw new CustomException(ErrorCode.TOO_MANY_INQUIRIES);
    }
    Inquiry inquiry = inquiryRepository.save(new Inquiry(memberId, request));
    inquiryImages.attach(inquiry, request.imageFileIds());
    if (request.type() == InquiryType.BUG) {
      eventPublisher.publishEvent(new BugReported(inquiry.getId()));
    }
    return inquiryImages.withImages(inquiry);
  }

  @Transactional(readOnly = true)
  public Page<InquiryResponse> getMine(UUID memberId, int page, int size) {
    Page<Inquiry> found = inquiryRepository.findByMemberIdOrderByCreatedAtDescId(memberId, PageRequest.of(page, size));
    return new PageImpl<>(inquiryImages.withImages(found.getContent()), found.getPageable(), found.getTotalElements());
  }

  // 알림을 누르지 않고 직접 열어 봐도 답변 알림을 읽은 것으로 한다
  public InquiryResponse getMine(UUID id, UUID memberId) {
    Inquiry inquiry = find(id, memberId);
    if (inquiry.getAnswer() != null) {
      notificationRepository.readByPath(memberId, InquiryAnswerNotifier.path(id));
    }
    return inquiryImages.withImages(inquiry);
  }

  @Transactional(readOnly = true)
  public StoredFile getImage(UUID id, UUID fileId, UUID memberId) {
    return inquiryImages.get(find(id, memberId).getId(), fileId);
  }

  // 버튼을 두 번 누르거나 답을 받지 못해 다시 보낸 것이면 앞에서 만든 문의를 준다
  private Optional<InquiryResponse> findSent(UUID memberId, InquiryRequest request) {
    return inquiryRepository.findByMemberIdAndTypeAndContentAndCreatedAtAfter(memberId, request.type(), request.content(),
            Instant.now().minus(SAME_REQUEST)).stream()
        .map(inquiryImages::withImages)
        .filter(inquiry -> inquiry.images().stream().map(FileResponse::id).toList().equals(request.imageFileIds()))
        .findFirst();
  }

  private Inquiry find(UUID id, UUID memberId) {
    return inquiryRepository.findByIdAndMemberId(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
