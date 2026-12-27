package com.twinfang.sejongcampus.emoticon.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.emoticon.application.dto.request.AdminEmoticonPackRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.request.EmoticonPackStatusRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.response.AdminEmoticonPackResponse;
import com.twinfang.sejongcampus.emoticon.application.dto.response.AdminEmoticonPackResponse.Applicant;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonResponse;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackStatus;
import com.twinfang.sejongcampus.emoticon.infrastructure.entity.EmoticonPack;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.EmoticonPackRepository;
import com.twinfang.sejongcampus.emoticon.infrastructure.repository.ReceivedPackRepository;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminEmoticonService {

  private final EmoticonPackRepository packRepository;
  private final ReceivedPackRepository receivedPackRepository;
  private final EmoticonImages emoticonImages;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<AdminEmoticonPackResponse> getPacks(EmoticonPackStatus status, int page, int size) {
    Page<EmoticonPack> packs = packRepository.findByStatusOrderByCreatedAtDescId(status, PageRequest.of(page, size));
    return new PageImpl<>(toResponses(packs.getContent()), packs.getPageable(), packs.getTotalElements());
  }

  @Transactional(readOnly = true)
  public AdminEmoticonPackResponse getPack(UUID id) {
    return toResponse(require(id));
  }

  public AdminEmoticonPackResponse create(AdminEmoticonPackRequest request, String adminName) {
    EmoticonPack pack = packRepository.save(EmoticonPack.official(request.name().strip(), request.summary().strip(), request.maker().strip(),
        request.defaultPack(), adminName));
    return finish(pack, request, AdminActionType.EMOTICON_CREATE, adminName);
  }

  public AdminEmoticonPackResponse update(UUID id, AdminEmoticonPackRequest request, String adminName) {
    EmoticonPack pack = requireVersion(id, request.version());
    pack.editByAdmin(request.name().strip(), request.summary().strip(), request.maker().strip(), request.defaultPack(), adminName);
    return finish(pack, request, AdminActionType.EMOTICON_UPDATE, adminName);
  }

  public AdminEmoticonPackResponse changeStatus(UUID id, EmoticonPackStatusRequest request, String adminName) {
    EmoticonPack pack = requireVersion(id, request.version());
    boolean waiting = !pack.isPublished();
    // 신청은 승인하거나 돌려보내고, 공개한 묶음은 내리거나 막거나 다시 올린다
    boolean allowed = switch (request.status()) {
      case PENDING -> false;
      case APPROVED -> true;
      case REJECTED -> waiting;
      case CLOSED, BLOCKED -> !waiting;
    };
    if (!allowed) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    pack.handle(request.status(), request.rejectReason(), adminName);
    packRepository.flush();
    record(adminName, AdminActionType.valueOf("EMOTICON_" + request.status()), pack);
    if (waiting) {
      notifyResult(pack);
    }
    return toResponse(pack);
  }

  private AdminEmoticonPackResponse finish(EmoticonPack pack, AdminEmoticonPackRequest request, AdminActionType type, String adminName) {
    emoticonImages.replace(pack, null, request.emoticons());
    packRepository.flush();
    record(adminName, type, pack);
    return toResponse(pack);
  }

  private void record(String adminName, AdminActionType type, EmoticonPack pack) {
    Applicant applicant = findApplicants(List.of(pack)).get(pack.getMemberId());
    adminActionRepository.insert(adminName, type, applicant == null ? "" : applicant.studentId(), pack.getName());
  }

  // 고쳐서 다시 신청할 수 있어 버전마다 알린다
  private void notifyResult(EmoticonPack pack) {
    boolean approved = pack.getStatus() == EmoticonPackStatus.APPROVED;
    if (pack.getMemberId() == null || (!approved && pack.getStatus() != EmoticonPackStatus.REJECTED)) {
      return;
    }
    eventPublisher.publishEvent(new NotificationRequested(pack.getMemberId(), NotificationKind.EMOTICON_APPLICATION,
        "EMOTICON:" + pack.getId() + ":" + pack.getVersion(),
        approved ? pack.getName() + " 이모티콘을 공개했어요" : pack.getName() + " 이모티콘 신청을 돌려보냈어요",
        approved ? "이제 학생들이 받아서 쓸 수 있어요." : pack.getRejectReason(), "/emoticons/applications"));
  }

  private AdminEmoticonPackResponse toResponse(EmoticonPack pack) {
    return toResponses(List.of(pack)).getFirst();
  }

  private List<AdminEmoticonPackResponse> toResponses(List<EmoticonPack> packs) {
    List<UUID> ids = packs.stream().map(EmoticonPack::getId).toList();
    Map<UUID, List<EmoticonResponse>> emoticons = emoticonImages.find(ids);
    Map<UUID, Integer> received = receivedPackRepository.count(ids);
    Map<UUID, Applicant> applicants = findApplicants(packs);
    return packs.stream().map(pack -> AdminEmoticonPackResponse.of(pack, received.getOrDefault(pack.getId(), 0),
        applicants.get(pack.getMemberId()), emoticons.getOrDefault(pack.getId(), List.of()))).toList();
  }

  private Map<UUID, Applicant> findApplicants(List<EmoticonPack> packs) {
    return memberRepository.findAllById(packs.stream().map(EmoticonPack::getMemberId).filter(Objects::nonNull).distinct().toList()).stream()
        .collect(Collectors.toMap(Member::getId, member -> new Applicant(member.getId(), member.getStudentId(), member.getName())));
  }

  private EmoticonPack requireVersion(UUID id, Long version) {
    EmoticonPack pack = require(id);
    if (!Objects.equals(pack.getVersion(), version)) {
      throw new CustomException(ErrorCode.EMOTICON_PACK_CHANGED);
    }
    return pack;
  }

  private EmoticonPack require(UUID id) {
    return packRepository.findById(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
