package com.twinfang.sejongcampus.appadmin.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminCandidateResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminResponse;
import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 앱에서 관리 기능을 쓸 학생의 목록 */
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
  public void register(UUID memberId, String adminName) {
    Member member = memberRepository.findById(memberId).filter(it -> it.getConsentedAt() != null)
        .orElseThrow(() -> new CustomException(ErrorCode.APP_ADMIN_NOT_MEMBER));
    if (!appAdminRepository.insert(memberId, adminName)) {
      throw new CustomException(ErrorCode.APP_ADMIN_EXISTS);
    }
    adminActionRepository.insert(adminName, AdminActionType.APP_ADMIN_ADD, member.getStudentId(), "");
  }

  @Transactional
  public void remove(UUID memberId, String adminName) {
    Member member = memberRepository.findById(memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (!appAdminRepository.delete(memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    adminActionRepository.insert(adminName, AdminActionType.APP_ADMIN_REMOVE, member.getStudentId(), "");
  }

  public boolean isAdmin(UUID memberId) {
    return appAdminRepository.findName(memberId).isPresent();
  }

  public void open(UUID memberId) {
    appAdminRepository.updateLastOpenedAt(memberId);
  }
}
