package com.twinfang.sejongcampus.appadmin.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminCandidateResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminResponse;
import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 관리자로 등록한 학생과 그 권한. 웹과 앱에 똑같이 적용한다 */
@Service
@RequiredArgsConstructor
public class AppAdminService {

  private final AppAdminRepository appAdminRepository;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  public List<AppAdminResponse> getAdmins() {
    return appAdminRepository.findAll();
  }

  public AppAdminCandidateResponse findCandidate(String studentId) {
    Member member = memberRepository.findByStudentIdAndConsentedAtIsNotNull(studentId.strip())
        .orElseThrow(() -> new CustomException(ErrorCode.APP_ADMIN_NOT_MEMBER));
    if (isAdmin(member.getId())) {
      throw new CustomException(ErrorCode.APP_ADMIN_EXISTS);
    }
    return new AppAdminCandidateResponse(member.getId(), member.getStudentId(), member.getName(), member.getMajor());
  }

  @Transactional
  public void register(UUID memberId, Set<AdminPermission> permissions, String adminName) {
    Member member = memberRepository.findById(memberId).filter(it -> it.getConsentedAt() != null)
        .orElseThrow(() -> new CustomException(ErrorCode.APP_ADMIN_NOT_MEMBER));
    if (!appAdminRepository.insert(memberId, adminName, permissions)) {
      throw new CustomException(ErrorCode.APP_ADMIN_EXISTS);
    }
    adminActionRepository.insert(adminName, AdminActionType.APP_ADMIN_ADD, member.getStudentId(), describe(permissions));
  }

  @Transactional
  public void remove(UUID memberId, String adminName) {
    Member member = findChangeable(memberId);
    appAdminRepository.delete(memberId);
    adminActionRepository.insert(adminName, AdminActionType.APP_ADMIN_REMOVE, member.getStudentId(), "");
  }

  @Transactional
  public void updatePermissions(UUID memberId, Set<AdminPermission> permissions, String adminName) {
    Member member = findChangeable(memberId);
    appAdminRepository.updatePermissions(memberId, permissions);
    adminActionRepository.insert(adminName, AdminActionType.APP_ADMIN_PERMISSIONS_CHANGE, member.getStudentId(), describe(permissions));
  }

  /** 최고 관리자가 스스로 넘기거나 빼앗기지 않게 비상용 계정만 정한다 */
  @Transactional
  public void changeOwner(UUID memberId, CurrentAdmin admin) {
    if (!admin.emergency()) {
      throw new CustomException(ErrorCode.APP_ADMIN_EMERGENCY_ONLY);
    }
    Member member = findRegistered(memberId);
    appAdminRepository.updateOwner(memberId);
    adminActionRepository.insert(admin.name(), AdminActionType.APP_ADMIN_OWNER_CHANGE, member.getStudentId(), "");
  }

  private Member findChangeable(UUID memberId) {
    Member member = findRegistered(memberId);
    if (appAdminRepository.findAdmin(memberId).filter(CurrentAdmin::owner).isPresent()) {
      throw new CustomException(ErrorCode.APP_ADMIN_OWNER);
    }
    return member;
  }

  private Member findRegistered(UUID memberId) {
    return memberRepository.findById(memberId).filter(it -> isAdmin(memberId))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private String describe(Set<AdminPermission> permissions) {
    return permissions.isEmpty() ? "권한 없음" : permissions.stream().sorted().map(AdminPermission::getLabel).collect(Collectors.joining(", "));
  }

  public boolean isAdmin(UUID memberId) {
    return appAdminRepository.findName(memberId).isPresent();
  }

  public void open(UUID memberId) {
    appAdminRepository.updateLastOpenedAt(memberId);
  }
}
