package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubManagerRequest;
import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.Managership;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 운영진의 권한과 직책. 회장은 동아리마다 한 명이다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubManagerService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubMembershipService membershipService;
  private final ClubRepository clubRepository;
  private final ApplicationEventPublisher eventPublisher;

  /** id는 회원이 아니라 명단의 줄이다. 회장으로 정하면 회장을 넘기는 것이고 나는 STAFF가 된다 */
  public void change(UUID clubId, UUID id, UUID managerId, ClubManagerRequest request) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireManager(clubId, managerId);
    UUID targetId = findPersonId(clubId, id);
    clubAccess.requireGradeChange(clubId, managerId, targetId, request.grade());
    change(clubId, targetId, request);
  }

  public void remove(UUID clubId, UUID id, UUID managerId) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireManager(clubId, managerId);
    UUID targetId = findPersonId(clubId, id);
    clubAccess.requireGradeChange(clubId, managerId, targetId, null);
    remove(clubId, targetId);
  }

  /** 스스로 그만둔다. 회장은 먼저 넘겨야 한다 */
  public void resign(UUID clubId, UUID memberId) {
    clubMemberRepository.lock(clubId);
    if (clubAccess.requireManager(clubId, memberId).grade() == ClubGrade.PRESIDENT) {
      throw new CustomException(ErrorCode.CLUB_PRESIDENT_CANNOT_LEAVE);
    }
    remove(clubId, memberId);
  }

  /** 맡은 일과 권한을 받을 사람에게 넘기고 나는 운영진에서 빠진다. 받을 사람의 권한이 나보다 낮지 않으면 그대로 둔다 */
  public void transfer(UUID clubId, UUID memberId, String code) {
    clubMemberRepository.lock(clubId);
    Managership mine = clubAccess.requireManager(clubId, memberId);
    UUID receiverId = clubMemberRepository.findByCode(ClubCodes.normalize(code))
        .filter(id -> !id.equals(memberId))
        .orElseThrow(() -> new CustomException(ErrorCode.CLUB_TRANSFER_CODE_WRONG));
    remove(clubId, memberId);
    ClubGrade current = clubMemberRepository.findManagership(clubId, receiverId).map(Managership::grade).orElse(null);
    if (isHigher(mine.grade(), current)) {
      clubMemberRepository.saveManager(clubId, receiverId, mine.role(), mine.grade());
      notifyGrade(clubId, receiverId, mine.grade());
    }
  }

  /** 신청을 승인한다. 결과는 부르는 쪽이 알린다. 그사이 운영진이 됐으면 그대로 둔다 */
  void approve(UUID clubId, UUID memberId, String role) {
    clubMemberRepository.lock(clubId);
    if (clubMemberRepository.findManagership(clubId, memberId).isPresent()) {
      return;
    }
    ClubGrade grade = clubMemberRepository.findManagers(clubId).isEmpty() ? ClubGrade.PRESIDENT
        : ClubGrade.of(role, clubMemberRepository.findPresidentId(clubId).isPresent());
    clubMemberRepository.saveManager(clubId, memberId, role, grade);
  }

  /** 권한은 부르는 쪽이 확인한다. 부원이나 운영진만 정할 수 있다 */
  void change(UUID clubId, UUID memberId, ClubManagerRequest request) {
    clubMemberRepository.lock(clubId);
    if (!clubAccess.isMember(clubId, memberId)) {
      throw notFound();
    }
    Managership current = clubMemberRepository.findManagership(clubId, memberId).orElse(null);
    ClubGrade before = current == null ? null : current.grade();
    if (request.grade() == ClubGrade.PRESIDENT) {
      clubMemberRepository.findPresidentId(clubId).filter(id -> !id.equals(memberId))
          .ifPresent(id -> clubMemberRepository.saveManager(clubId, id, ClubGrade.STAFF.getLabel(), ClubGrade.STAFF));
    }
    boolean written = request.role() != null && !request.role().isBlank();
    String role = written ? request.role().strip() : before == request.grade() ? current.role() : request.grade().getLabel();
    clubMemberRepository.saveManager(clubId, memberId, role, request.grade());
    if (isHigher(request.grade(), before)) {
      notifyGrade(clubId, memberId, request.grade());
    }
  }

  /** 권한은 부르는 쪽이 확인한다. 부원이 아니면 동아리 채팅방에서도 나간다 */
  void remove(UUID clubId, UUID memberId) {
    clubMemberRepository.lock(clubId);
    if (clubMemberRepository.removeManager(clubId, memberId) == 0) {
      throw notFound();
    }
    membershipService.clearOutsider(clubId, memberId);
  }

  private boolean isHigher(ClubGrade grade, ClubGrade current) {
    return current == null || grade.compareTo(current) > 0;
  }

  private UUID findPersonId(UUID clubId, UUID id) {
    return clubMemberRepository.findPersonId(clubId, id).orElseThrow(this::notFound);
  }

  // 그만뒀다가 다시 돼도 알리도록 key를 매번 새로 만든다
  private void notifyGrade(UUID clubId, UUID memberId, ClubGrade grade) {
    String clubName = clubRepository.findById(clubId).orElseThrow(this::notFound).getName();
    eventPublisher.publishEvent(new NotificationRequested(memberId, NotificationKind.CLUB_MANAGER, "CLUB_MANAGER:" + UUID.randomUUID(),
        "%s %s이 됐어요".formatted(clubName, grade.getLabel()), "이제 부원과 명부를 관리할 수 있어요.", "/clubs/mine"));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
