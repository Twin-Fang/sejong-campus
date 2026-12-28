package com.twinfang.sejongcampus.official.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.friend.application.service.FriendSearchLimiter;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialCandidateResponse;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialOperatorResponse;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.core.OfficialRole;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 대표가 운영자를 넣고 뺀다. 누가 바꿨는지는 관리자가 볼 수 있게 관리 기록에 남긴다. 동아리는 동아리 화면에서만 바꾼다 */
@Service
@RequiredArgsConstructor
@Transactional
public class OfficialOperatorService {

  private final OfficialAccountRepository accountRepository;
  private final OfficialAccess access;
  private final OfficialNotices notices;
  private final MemberRepository memberRepository;
  private final FriendSearchLimiter searchLimiter;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<OfficialOperatorResponse> getOperators(UUID id, UUID memberId) {
    access.requireOperator(id, memberId);
    return accountRepository.findOperators(id).stream()
        .map(it -> new OfficialOperatorResponse(it.memberId(), it.name(), it.avatar(), it.photoUrl(), it.role().getLabel(), it.memberId().equals(memberId))).toList();
  }

  /** 학번을 차례로 넣어 학생을 알아내지 못하게 횟수를 센다 */
  public OfficialCandidateResponse findCandidate(UUID id, UUID leaderId, String studentId) {
    access.requireLeader(id, leaderId);
    Member member = findStudent(leaderId, studentId);
    return new OfficialCandidateResponse(member.getName(), member.getMajor(), member.getAvatar(), member.getPhotoUrl());
  }

  public void add(UUID id, UUID leaderId, String studentId) {
    OfficialAccount account = lock(id);
    access.requireLeader(id, leaderId);
    Member member = findStudent(leaderId, studentId);
    if (!accountRepository.addOperator(id, member.getId())) {
      throw new CustomException(ErrorCode.OFFICIAL_ALREADY_OPERATOR);
    }
    notices.notifyAdded(account, member.getId());
    record(leaderId, AdminActionType.OFFICIAL_OPERATOR_ADD, member.getId(), account);
  }

  public void remove(UUID id, UUID leaderId, UUID memberId) {
    OfficialAccount account = lock(id);
    access.requireLeader(id, leaderId);
    if (leaderId.equals(memberId)) {
      throw new CustomException(ErrorCode.OFFICIAL_LEADER_CANNOT_LEAVE);
    }
    removeOperator(id, memberId);
    notices.notifyRemoved(account, memberId);
    record(leaderId, AdminActionType.OFFICIAL_OPERATOR_REMOVE, memberId, account);
  }

  /** 스스로 그만둔다. 대표는 먼저 넘겨야 한다 */
  public void resign(UUID id, UUID memberId) {
    OfficialAccount account = lock(id);
    if (access.requireOperator(id, memberId) == OfficialRole.LEADER) {
      throw new CustomException(ErrorCode.OFFICIAL_LEADER_CANNOT_LEAVE);
    }
    removeOperator(id, memberId);
    record(memberId, AdminActionType.OFFICIAL_OPERATOR_REMOVE, memberId, account);
  }

  /** 운영자에게 대표를 넘기고 나는 운영자로 남는다 */
  public void transfer(UUID id, UUID leaderId, UUID memberId) {
    OfficialAccount account = lock(id);
    access.requireLeader(id, leaderId);
    if (accountRepository.findRole(id, memberId).isEmpty()) {
      throw notFound();
    }
    accountRepository.changeLeader(id, memberId);
    notices.notifyLeader(account, memberId);
    record(leaderId, AdminActionType.OFFICIAL_LEADER_CHANGE, memberId, account);
  }

  private OfficialAccount lock(UUID id) {
    accountRepository.lock(id);
    OfficialAccount account = accountRepository.find(id).orElseThrow(this::notFound);
    if (account.kind() == OfficialKind.CLUB) {
      throw new CustomException(ErrorCode.OFFICIAL_CLUB_ONLY);
    }
    return account;
  }

  private void removeOperator(UUID id, UUID memberId) {
    if (!accountRepository.removeOperator(id, memberId)) {
      throw notFound();
    }
  }

  // 검색을 꺼 둔 학생은 대표도 찾을 수 없다. 관리자는 넣을 수 있다
  private Member findStudent(UUID leaderId, String studentId) {
    searchLimiter.check(leaderId);
    return memberRepository.findByStudentIdAndConsentedAtIsNotNull(studentId.strip()).filter(Member::isSearchable)
        .orElseThrow(() -> new CustomException(ErrorCode.OFFICIAL_STUDENT_NOT_FOUND));
  }

  private void record(UUID actorId, AdminActionType type, UUID memberId, OfficialAccount account) {
    adminActionRepository.insert("운영자 " + studentId(actorId), type, studentId(memberId), account.name(), account.id());
  }

  private String studentId(UUID memberId) {
    return memberRepository.findById(memberId).orElseThrow(this::notFound).getStudentId();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
