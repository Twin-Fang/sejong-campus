package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubNoticeRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubNoticeResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPersonResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonState;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubNoticeRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubNoticeRepository.NoticeRow;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 부원에게만 보내는 공지. 누구나 보는 모집 글과 소식은 ClubPost다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubNoticeService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubNoticeRepository noticeRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<ClubNoticeResponse> getNotices(UUID clubId, UUID memberId, int page, int size) {
    return getNotices(clubId, clubAccess.asMember(clubId, memberId), page, size);
  }

  /** 열면 읽은 것으로 남긴다 */
  public ClubNoticeResponse getNotice(UUID clubId, UUID id, UUID memberId) {
    Viewer viewer = clubAccess.asMember(clubId, memberId);
    noticeRepository.find(clubId, id, memberId).filter(notice -> !notice.read()).ifPresent(notice -> noticeRepository.read(id, memberId));
    return getNotice(clubId, id, viewer);
  }

  public UUID create(UUID clubId, UUID managerId, ClubNoticeRequest request) {
    return create(clubId, clubAccess.asManager(clubId, managerId), request);
  }

  public void update(UUID clubId, UUID id, UUID managerId, ClubNoticeRequest request) {
    clubAccess.requireManager(clubId, managerId);
    update(clubId, id, request);
  }

  public void delete(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    delete(clubId, id);
  }

  public ClubRemindedResponse remind(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return remind(clubId, id);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  Page<ClubNoticeResponse> getNotices(UUID clubId, Viewer viewer, int page, int size) {
    PageRequest pageable = PageRequest.of(page, size);
    int total = clubMemberRepository.countPeople(clubId);
    List<ClubNoticeResponse> notices = noticeRepository.findAll(clubId, viewer.memberId(), size, pageable.getOffset()).stream()
        .map(row -> toResponse(row, null, viewer, total, null)).toList();
    return new PageImpl<>(notices, pageable, noticeRepository.count(clubId));
  }

  ClubNoticeResponse getNotice(UUID clubId, UUID id, Viewer viewer) {
    NoticeRow notice = noticeRepository.find(clubId, id, viewer.memberId()).orElseThrow(this::notFound);
    if (!viewer.manager()) {
      return toResponse(notice, notice.content(), viewer, 0, null);
    }
    List<PersonState> people = noticeRepository.findPeople(clubId, id);
    return toResponse(notice, notice.content(), viewer, people.size(), ClubPersonResponse.listOf(people, false));
  }

  /** 쓴 사람은 읽은 것으로 하고 알리지 않는다 */
  UUID create(UUID clubId, Viewer author, ClubNoticeRequest request) {
    UUID id = noticeRepository.create(clubId, author.memberId(), request);
    if (author.memberId() != null) {
      noticeRepository.read(id, author.memberId());
    }
    notifyUnread(clubId, id, "CLUB_NOTICE:" + id, " 공지가 새로 올라왔어요", request.title());
    return id;
  }

  void update(UUID clubId, UUID id, ClubNoticeRequest request) {
    find(clubId, id);
    noticeRepository.update(id, request);
  }

  void delete(UUID clubId, UUID id) {
    find(clubId, id);
    noticeRepository.delete(id);
  }

  /** 읽지 않은 사람에게 하루 한 번 다시 알린다 */
  ClubRemindedResponse remind(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    NoticeRow notice = find(clubId, id);
    LocalDate today = LocalDate.now(ClubTimes.SEOUL);
    if (today.equals(notice.remindedOn())) {
      throw new CustomException(ErrorCode.CLUB_ALREADY_REMINDED);
    }
    int reminded = notifyUnread(clubId, id, "CLUB_NOTICE_REMIND:" + id + ":" + today, " 공지를 확인해 주세요", notice.title());
    if (reminded > 0) {
      noticeRepository.markReminded(id, today);
    }
    return new ClubRemindedResponse(reminded);
  }

  String titleOf(UUID clubId, UUID id) {
    return find(clubId, id).title();
  }

  private int notifyUnread(UUID clubId, UUID id, String key, String title, String body) {
    List<UUID> unread = noticeRepository.findPeople(clubId, id).stream().filter(it -> !it.done()).map(PersonState::memberId).toList();
    eventPublisher.publishEvent(new GroupNotificationRequested(unread, NotificationKind.CLUB_NOTICE, key,
        clubMemberRepository.getClubName(clubId) + title, body, "/clubs/" + clubId + "/notices/" + id));
    return unread.size();
  }

  private ClubNoticeResponse toResponse(NoticeRow row, String content, Viewer viewer, int total, List<ClubPersonResponse> unread) {
    String author = row.authorName() == null ? null
        : AuthorDisplay.FULL.label(row.authorStudentId(), row.authorMajor(), row.authorName(), null);
    boolean manager = viewer.manager();
    return new ClubNoticeResponse(row.id(), row.title(), content, author, row.createdAt(), row.updatedAt(), row.read(),
        manager ? row.readCount() : null, manager ? total : null, manager ? row.remindedOn() : null, unread);
  }

  private NoticeRow find(UUID clubId, UUID id) {
    return noticeRepository.find(clubId, id, null).orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
