package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.ClubMemberAddedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubMembersResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubMembersResponse.Person;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubNoticeRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPollRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 동아리의 소속 부원 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubMembershipService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubChatService clubChatService;
  private final ClubRosterRepository clubRosterRepository;
  private final ClubNoticeRepository clubNoticeRepository;
  private final ClubEventRepository clubEventRepository;
  private final ClubPollRepository clubPollRepository;
  private final ClubRecruitApplicationRepository recruitApplicationRepository;
  private final MemberRepository memberRepository;
  private final ClubRepository clubRepository;
  private final ApplicationEventPublisher eventPublisher;

  /** 학번은 운영진에게만 준다 */
  @Transactional(readOnly = true)
  public ClubMembersResponse getMembers(UUID clubId, UUID memberId) {
    clubAccess.requireMember(clubId, memberId);
    boolean manager = clubAccess.isManager(clubId, memberId);
    return new ClubMembersResponse(
        clubMemberRepository.findManagerPeople(clubId).stream().map(row -> Person.of(row, memberId, manager)).toList(),
        clubMemberRepository.findPeople(clubId).stream().map(row -> Person.of(row, memberId, manager)).toList());
  }

  public ClubMemberAddedResponse add(UUID clubId, List<String> studentIds, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return add(clubId, studentIds);
  }

  /** 권한은 부르는 쪽이 확인한다. 새로 넣은 학생에게만 알린다 */
  ClubMemberAddedResponse add(UUID clubId, List<String> studentIds) {
    clubMemberRepository.lock(clubId);
    Set<String> requested = studentIds.stream().map(String::strip).collect(Collectors.toCollection(LinkedHashSet::new));
    Map<String, Member> registered = memberRepository.findByStudentIdInAndConsentedAtIsNotNull(requested).stream()
        .collect(Collectors.toMap(Member::getStudentId, Function.identity()));
    List<String> added = new ArrayList<>();
    List<String> already = new ArrayList<>();
    List<String> unknown = new ArrayList<>();
    requested.forEach(studentId -> {
      Member member = registered.get(studentId);
      if (member == null) {
        unknown.add(studentId);
      } else {
        (clubMemberRepository.addMember(clubId, member.getId()) ? added : already).add(studentId);
      }
    });
    if (!added.isEmpty()) {
      String clubName = clubRepository.findById(clubId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)).getName();
      added.forEach(studentId -> eventPublisher.publishEvent(toNotification(registered.get(studentId).getId(), clubId, clubName)));
    }
    return new ClubMemberAddedResponse(added, already, unknown);
  }

  /** 가입을 승인한다. 권한은 부르는 쪽이 확인한다. 새로 부원이 된 학생에게만 알린다 */
  void addAll(UUID clubId, List<UUID> memberIds) {
    String clubName = clubMemberRepository.getClubName(clubId);
    memberIds.stream().filter(memberId -> clubMemberRepository.addMember(clubId, memberId))
        .forEach(memberId -> eventPublisher.publishEvent(toNotification(memberId, clubId, clubName)));
  }

  // 빠졌다가 다시 들어와도 알리도록 key를 매번 새로 만든다
  private NotificationRequested toNotification(UUID memberId, UUID clubId, String clubName) {
    return new NotificationRequested(memberId, NotificationKind.CLUB_MEMBER, "CLUB_MEMBER:" + UUID.randomUUID(),
        clubName + " 부원이 됐어요", "동아리에서 부원과 채팅방을 확인해 보세요.", "/clubs/" + clubId);
  }

  /** id는 회원이 아니라 명단의 줄이다 */
  public void remove(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    remove(clubId, clubMemberRepository.findMemberId(clubId, id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)));
  }

  /** 스스로 빠질 때도 부른다. 채팅방에서도 나간다. 이미 부원이 아니면 false다 */
  public boolean remove(UUID clubId, UUID memberId) {
    clubMemberRepository.lock(clubId);
    boolean removed = clubMemberRepository.removeMember(clubId, memberId);
    clearOutsider(clubId, memberId);
    return removed;
  }

  /**
   * 부원에서 빠지거나 운영진을 그만둔 뒤에 부른다. 이제 부원도 운영진도 아니면 채팅방에서 내보내고 명부, 공지, 행사, 투표에 남긴 것과 합격한 지원서를 지운다.
   * 신청서로 받은 행사의 답, 송금 캡처, 참가비 기록은 회계에 쓰므로 남긴다
   */
  void clearOutsider(UUID clubId, UUID memberId) {
    clubChatService.removeOutsider(clubId, memberId);
    clubRosterRepository.deleteOutsider(clubId, memberId);
    clubNoticeRepository.deleteOutsider(clubId, memberId);
    clubEventRepository.deleteOutsiderAnswers(memberId);
    clubPollRepository.deleteOutsider(clubId, memberId);
    recruitApplicationRepository.deleteOutsider(clubId, memberId);
  }
}
