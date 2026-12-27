package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.dto.request.ClubAudienceRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubGuideRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubGuideResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubAudienceResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubGuideResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubGuideRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubGuideRepository.Leader;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 세종캠퍼스가 동아리 회장단에게 보내는 안내. 회장단이 바뀌면 새 회장단이 지난 안내까지 본다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubGuideService {

  private final ClubAccess clubAccess;
  private final ClubLeaderRepository leaderRepository;
  private final ClubGuideRepository guideRepository;
  private final AdminActionRepository adminActionRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<ClubGuideResponse> getGuides(UUID clubId, UUID memberId, int page, int size) {
    clubAccess.requireLeader(clubId, memberId);
    PageRequest pageable = PageRequest.of(page, size);
    List<ClubGuideResponse> guides = guideRepository.findMine(clubId, memberId, size, pageable.getOffset()).stream()
        .map(guide -> new ClubGuideResponse(guide.id(), guide.title(), null, guide.createdAt(), guide.read())).toList();
    return new PageImpl<>(guides, pageable, guideRepository.countMine(clubId, memberId));
  }

  /** 열면 읽은 것으로 남긴다. 회장에게만 보낸 안내는 부회장에게 없는 안내다 */
  public ClubGuideResponse getGuide(UUID clubId, UUID id, UUID memberId) {
    clubAccess.requireLeader(clubId, memberId);
    ClubGuideResponse guide = guideRepository.findMine(clubId, id, memberId).orElseThrow(this::notFound);
    guideRepository.read(id, memberId);
    return guide;
  }

  // 아래는 관리자의 일이다
  @Transactional(readOnly = true)
  public ClubAudienceResponse count(ClubAudienceRequest audience) {
    return leaderRepository.count(audience.presidentOnly(), audience.clubIds());
  }

  @Transactional(readOnly = true)
  public Page<AdminClubGuideResponse> getSent(int page, int size) {
    PageRequest pageable = PageRequest.of(page, size);
    return new PageImpl<>(guideRepository.findAll(size, pageable.getOffset()), pageable, guideRepository.count());
  }

  @Transactional(readOnly = true)
  public AdminClubGuideResponse getSent(UUID id) {
    return find(id).withUnread(findUnread(id).stream().map(leader -> new AdminClubGuideResponse.Leader(
        AuthorDisplay.FULL.label(leader.studentId(), leader.major(), leader.name(), null), leader.positions())).toList());
  }

  public UUID send(ClubGuideRequest request, String adminName) {
    if (leaderRepository.count(request.audience().presidentOnly(), request.audience().clubIds()).memberCount() == 0) {
      throw new CustomException(ErrorCode.CLUB_LEADER_EMPTY);
    }
    UUID id = guideRepository.create(request, adminName);
    adminActionRepository.insert(adminName, AdminActionType.CLUB_GUIDE_SEND, request.title());
    notifyLeaders(id, guideRepository.findLeaders(id), "CLUB_GUIDE:" + id, "세종캠퍼스에서 안내를 보냈어요", request.title());
    return id;
  }

  /** 읽지 않은 회장단에게 하루 한 번 다시 알린다 */
  public ClubRemindedResponse remind(UUID id, String adminName) {
    LocalDate today = LocalDate.now(ClubTimes.SEOUL);
    guideRepository.lock(id);
    AdminClubGuideResponse guide = find(id);
    if (today.equals(guide.remindedOn())) {
      throw new CustomException(ErrorCode.CLUB_ALREADY_REMINDED);
    }
    List<Leader> unread = findUnread(id);
    if (!unread.isEmpty()) {
      guideRepository.markReminded(id, today);
      adminActionRepository.insert(adminName, AdminActionType.CLUB_GUIDE_REMIND, guide.title());
      notifyLeaders(id, unread, "CLUB_GUIDE_REMIND:" + id + ":" + today, "세종캠퍼스 안내를 확인해 주세요", guide.title());
    }
    return new ClubRemindedResponse(unread.size());
  }

  public void delete(UUID id, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.CLUB_GUIDE_DELETE, find(id).title());
    guideRepository.delete(id);
  }

  private AdminClubGuideResponse find(UUID id) {
    return guideRepository.find(id).orElseThrow(this::notFound);
  }

  private List<Leader> findUnread(UUID id) {
    return guideRepository.findLeaders(id).stream().filter(leader -> !leader.done()).toList();
  }

  // 안내를 여는 주소가 동아리마다 달라서 나눠 보낸다. 두 동아리의 회장단은 한 곳에만 넣어 알림이 하나만 간다
  private void notifyLeaders(UUID id, List<Leader> leaders, String key, String title, String body) {
    leaders.stream().collect(Collectors.groupingBy(Leader::clubId, Collectors.mapping(Leader::memberId, Collectors.toList())))
        .forEach((clubId, memberIds) -> eventPublisher.publishEvent(new GroupNotificationRequested(memberIds, NotificationKind.CLUB_GUIDE, key,
            title, body, "/clubs/" + clubId + "/manage/guides/" + id)));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
