package com.twinfang.sejongcampus.inquiry.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryAnswerRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.request.InquiryStatusRequest;
import com.twinfang.sejongcampus.inquiry.application.dto.response.AdminInquiryResponse;
import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryCountResponse;
import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryResponse;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import com.twinfang.sejongcampus.inquiry.infrastructure.entity.Inquiry;
import com.twinfang.sejongcampus.inquiry.infrastructure.repository.InquiryRepository;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminInquiryService {

  private final InquiryRepository inquiryRepository;
  private final InquiryImages inquiryImages;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<AdminInquiryResponse> getInquiries(InquiryType type, InquiryStatus status, int page, int size) {
    Page<Inquiry> found = inquiryRepository.findForAdmin(type, status, PageRequest.of(page, size));
    Map<UUID, InquiryResponse> responses = inquiryImages.withImages(found.getContent()).stream()
        .collect(Collectors.toMap(InquiryResponse::id, Function.identity()));
    Map<UUID, Member> members = memberRepository.findAllById(found.stream().map(Inquiry::getMemberId).distinct().toList()).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
    return found.map(inquiry -> AdminInquiryResponse.of(inquiry, responses.get(inquiry.getId()), members.get(inquiry.getMemberId())));
  }

  @Transactional(readOnly = true)
  public AdminInquiryResponse getInquiry(UUID id) {
    Inquiry inquiry = inquiryRepository.findById(id).orElseThrow(this::notFound);
    return toResponse(inquiry, memberRepository.findById(inquiry.getMemberId()).orElseThrow(this::notFound));
  }

  @Transactional(readOnly = true)
  public List<InquiryCountResponse> getCounts() {
    return inquiryRepository.countPending();
  }

  @Transactional(readOnly = true)
  public StoredFile getImage(UUID id, UUID fileId) {
    return inquiryImages.get(id, fileId);
  }

  public AdminInquiryResponse changeStatus(UUID id, InquiryStatusRequest request, String adminName) {
    Inquiry inquiry = find(id, request.version());
    inquiry.changeStatus(request.status(), adminName);
    return save(inquiry, AdminActionType.valueOf("INQUIRY_" + request.status()), adminName);
  }

  public AdminInquiryResponse answer(UUID id, InquiryAnswerRequest request, String adminName) {
    Inquiry inquiry = find(id, request.version());
    if (inquiry.getAnswer() != null) {
      throw new CustomException(ErrorCode.INQUIRY_CHANGED);
    }
    inquiry.answer(request.answer().strip(), adminName);
    eventPublisher.publishEvent(new InquiryAnswered(id, inquiry.getMemberId(), inquiry.getAnswer()));
    return save(inquiry, AdminActionType.INQUIRY_ANSWER, adminName);
  }

  // 바뀐 버전을 돌려줘야 화면이 이어서 처리할 수 있어 먼저 저장한다. 관리 기록은 탈퇴해도 남으므로 문의 내용은 적지 않는다
  private AdminInquiryResponse save(Inquiry inquiry, AdminActionType action, String adminName) {
    inquiryRepository.flush();
    Member member = memberRepository.findById(inquiry.getMemberId()).orElseThrow(this::notFound);
    adminActionRepository.insert(adminName, action, member.getStudentId(), inquiry.getType().getLabel());
    return toResponse(inquiry, member);
  }

  private AdminInquiryResponse toResponse(Inquiry inquiry, Member member) {
    return AdminInquiryResponse.of(inquiry, inquiryImages.withImages(inquiry), member);
  }

  private Inquiry find(UUID id, long version) {
    Inquiry inquiry = inquiryRepository.findForUpdateById(id).orElseThrow(this::notFound);
    if (inquiry.getVersion() != version) {
      throw new CustomException(ErrorCode.INQUIRY_CHANGED);
    }
    return inquiry;
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
