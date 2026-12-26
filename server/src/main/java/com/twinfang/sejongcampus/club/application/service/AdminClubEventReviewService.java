package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPaymentRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.PastEventFormResponse;
import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 운영진이 하는 참석 신청서와 참가비의 일을 관리자가 모든 동아리에서 하고, 송금 캡처와 사진을 연 것까지 기록을 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminClubEventReviewService {

  private final ClubEventReviewService reviewService;
  private final ClubEventService eventService;
  private final ClubMemberRepository clubMemberRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<PastEventFormResponse> getPastForms(UUID clubId) {
    return reviewService.getPastForms(clubId);
  }

  @Transactional(readOnly = true)
  public ClubEventApplicationsResponse getApplications(UUID clubId, UUID eventId) {
    return reviewService.getApplications(clubId, eventId);
  }

  public ClubCsv download(UUID clubId, UUID eventId, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_DOWNLOAD, "", clubId, eventId, "");
    return reviewService.download(clubId, eventId);
  }

  public StoredFile getFile(UUID clubId, UUID eventId, UUID id, UUID fileId, String adminName) {
    StoredFile file = reviewService.getFile(clubId, eventId, id, fileId);
    record(adminName, AdminActionType.CLUB_EVENT_FILE_VIEW, reviewService.studentIdOf(file.getOwnerId()), clubId, eventId,
        file.getPurpose() == FilePurpose.CLUB_EVENT_RECEIPT ? " · 송금 캡처" : " · 사진");
    return file;
  }

  public void changePayment(UUID clubId, UUID eventId, UUID id, ClubPaymentRequest request, String adminName) {
    String studentId = reviewService.changePayment(clubId, eventId, id, request);
    record(adminName, AdminActionType.CLUB_EVENT_FEE_CHANGE, studentId, clubId, eventId, " · " + switch (request.status()) {
      case PAID -> ClubPaymentStatus.PAID.getLabel();
      case AGAIN -> "다시 요청함";
      default -> "되돌림";
    });
  }

  public void cancel(UUID clubId, UUID eventId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_APPLICATION_CANCEL, reviewService.cancel(clubId, eventId, id), clubId, eventId, "");
  }

  public ClubRemindedResponse remindFee(UUID clubId, UUID eventId, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_FEE_REMIND, "", clubId, eventId, "");
    return reviewService.remindFee(clubId, eventId);
  }

  private void record(String adminName, AdminActionType type, String studentId, UUID clubId, UUID eventId, String more) {
    String eventName = eventService.getHosted(clubId, eventId).name();
    adminActionRepository.insert(adminName, type, studentId, clubMemberRepository.getClubName(clubId) + " · " + eventName + more);
  }
}
