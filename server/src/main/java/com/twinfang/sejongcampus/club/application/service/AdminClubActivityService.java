package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubNoticeRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPollRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubNoticeResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.infrastructure.entity.Club;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 운영진이 하는 공지, 행사, 투표를 관리자가 모든 동아리에서 하고 기록을 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminClubActivityService {

  private final ClubNoticeService noticeService;
  private final ClubEventService eventService;
  private final ClubPollService pollService;
  private final ClubRepository clubRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<ClubNoticeResponse> getNotices(UUID clubId, int page, int size) {
    clubName(clubId);
    return noticeService.getNotices(clubId, Viewer.ADMIN, page, size);
  }

  @Transactional(readOnly = true)
  public ClubNoticeResponse getNotice(UUID clubId, UUID id) {
    return noticeService.getNotice(clubId, id, Viewer.ADMIN);
  }

  public UUID createNotice(UUID clubId, ClubNoticeRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_NOTICE_CREATE, clubId, request.title());
    return noticeService.create(clubId, Viewer.ADMIN, request);
  }

  public void updateNotice(UUID clubId, UUID id, ClubNoticeRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_NOTICE_UPDATE, clubId, noticeService.titleOf(clubId, id));
    noticeService.update(clubId, id, request);
  }

  public void deleteNotice(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_NOTICE_DELETE, clubId, noticeService.titleOf(clubId, id));
    noticeService.delete(clubId, id);
  }

  public ClubRemindedResponse remindNotice(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_NOTICE_REMIND, clubId, noticeService.titleOf(clubId, id));
    return noticeService.remind(clubId, id);
  }

  @Transactional(readOnly = true)
  public Page<ClubEventResponse> getEvents(UUID clubId, boolean past, int page, int size) {
    clubName(clubId);
    return eventService.getEvents(clubId, Viewer.ADMIN, past, page, size);
  }

  @Transactional(readOnly = true)
  public ClubEventResponse getEvent(UUID clubId, UUID id) {
    return eventService.getEvent(clubId, id, Viewer.ADMIN);
  }

  public UUID createEvent(UUID clubId, ClubEventRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_CREATE, clubId, request.name());
    return eventService.create(clubId, Viewer.ADMIN, request);
  }

  public void updateEvent(UUID clubId, UUID id, ClubEventRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_UPDATE, clubId, eventService.nameOf(clubId, id));
    eventService.update(clubId, id, Viewer.ADMIN, request);
  }

  public void deleteEvent(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_DELETE, clubId, eventService.nameOf(clubId, id));
    eventService.delete(clubId, id);
  }

  public ClubRemindedResponse remindEvent(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_REMIND, clubId, eventService.nameOf(clubId, id));
    return eventService.remind(clubId, id);
  }

  public void cancelEvent(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_CANCEL, clubId, eventService.nameOf(clubId, id));
    eventService.cancel(clubId, id, Viewer.ADMIN);
  }

  public void inviteClubs(UUID clubId, UUID id, List<UUID> clubIds, String adminName) {
    eventService.invite(clubId, id, clubIds);
    String invited = clubRepository.findAllById(clubIds).stream().map(Club::getName).collect(Collectors.joining(", "));
    record(adminName, AdminActionType.CLUB_EVENT_INVITE, clubId, eventService.nameOf(clubId, id) + " · " + invited);
  }

  public void removeEventClub(UUID clubId, UUID id, UUID invitedClubId, String adminName) {
    record(adminName, AdminActionType.CLUB_EVENT_CLUB_REMOVE, clubId, eventService.nameOf(clubId, id) + " · " + clubName(invitedClubId));
    eventService.removeClub(clubId, id, invitedClubId);
  }

  public void answerInvitation(UUID clubId, UUID id, boolean accepted, String adminName) {
    record(adminName, accepted ? AdminActionType.CLUB_EVENT_ACCEPT : AdminActionType.CLUB_EVENT_DECLINE, clubId, eventService.nameOf(clubId, id));
    eventService.answerInvitation(clubId, id, Viewer.ADMIN, accepted);
  }

  @Transactional(readOnly = true)
  public Page<ClubPollResponse> getPolls(UUID clubId, int page, int size) {
    clubName(clubId);
    return pollService.getPolls(clubId, Viewer.ADMIN, page, size);
  }

  @Transactional(readOnly = true)
  public ClubPollResponse getPoll(UUID clubId, UUID id) {
    return pollService.getPoll(clubId, id, Viewer.ADMIN);
  }

  public UUID createPoll(UUID clubId, ClubPollRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_POLL_CREATE, clubId, request.question());
    return pollService.create(clubId, Viewer.ADMIN, request);
  }

  public void updatePoll(UUID clubId, UUID id, ClubPollRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_POLL_UPDATE, clubId, pollService.questionOf(clubId, id));
    pollService.update(clubId, id, request);
  }

  public void deletePoll(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_POLL_DELETE, clubId, pollService.questionOf(clubId, id));
    pollService.delete(clubId, id);
  }

  public ClubRemindedResponse remindPoll(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_POLL_REMIND, clubId, pollService.questionOf(clubId, id));
    return pollService.remind(clubId, id);
  }

  public void closePoll(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_POLL_CLOSE, clubId, pollService.questionOf(clubId, id));
    pollService.close(clubId, id);
  }

  private void record(String adminName, AdminActionType type, UUID clubId, String title) {
    adminActionRepository.insert(adminName, type, clubName(clubId) + " · " + title);
  }

  private String clubName(UUID clubId) {
    return clubRepository.findById(clubId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)).getName();
  }
}
