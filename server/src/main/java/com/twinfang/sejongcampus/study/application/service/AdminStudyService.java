package com.twinfang.sejongcampus.study.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.study.application.dto.response.AdminStudyMemberResponse;
import com.twinfang.sejongcampus.study.application.dto.response.AdminStudySessionResponse;
import com.twinfang.sejongcampus.study.core.StudyEndReason;
import com.twinfang.sejongcampus.study.infrastructure.repository.AdminStudyRepository.Target;
import com.twinfang.sejongcampus.study.infrastructure.repository.AdminStudyRepository;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 관리자가 공부 기록을 보고 고친다. 고친 일은 같은 트랜잭션에서 관리 기록에 남기고, 이미 그 상태면 남기지 않는다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminStudyService {

  private static final int PAGE_SIZE = 20;
  private static final int MAX_ACTIONS = 200;
  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm").withZone(ZoneId.of("Asia/Seoul"));

  private final AdminStudyRepository adminStudyRepository;
  private final StudySessionRepository sessionRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<AdminStudyMemberResponse> getMembers(String query, boolean excludedOnly, int page) {
    return adminStudyRepository.findMembers(query, excludedOnly, PageRequest.of(page, PAGE_SIZE));
  }

  public Page<AdminStudySessionResponse> getSessions(UUID memberId, int page, String admin) {
    adminActionRepository.insertView(admin, findStudentId(memberId));
    return adminStudyRepository.findSessions(memberId, PageRequest.of(page, PAGE_SIZE));
  }

  /** 도는 중이면 끝내고 지워서 학생이 새로 시작할 수 있게 한다 */
  public void remove(UUID id, String reason, String admin) {
    Target target = findSession(id);
    sessionRepository.end(id, StudyEndReason.ADMIN);
    if (adminStudyRepository.changeRemoved(id, true)) {
      adminActionRepository.insert(admin, AdminActionType.STUDY_REMOVE, target.studentId(), describe(target) + ": " + reason, id);
    }
  }

  public void restore(UUID id, String admin) {
    Target target = findSession(id);
    if (adminStudyRepository.changeRemoved(id, false)) {
      adminActionRepository.insert(admin, AdminActionType.STUDY_RESTORE, target.studentId(), describe(target), id);
    }
  }

  public void exclude(UUID memberId, String reason, String admin) {
    String studentId = findStudentId(memberId);
    if (adminStudyRepository.exclude(memberId)) {
      adminActionRepository.insert(admin, AdminActionType.STUDY_EXCLUDE, studentId, reason);
    }
  }

  public void include(UUID memberId, String admin) {
    String studentId = findStudentId(memberId);
    if (adminStudyRepository.include(memberId)) {
      adminActionRepository.insert(admin, AdminActionType.STUDY_INCLUDE, studentId, "");
    }
  }

  @Transactional(readOnly = true)
  public List<AdminActionResponse> getActions() {
    return adminActionRepository.findRecent("STUDY_", MAX_ACTIONS);
  }

  private Target findSession(UUID id) {
    return adminStudyRepository.findSession(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private String findStudentId(UUID memberId) {
    return adminStudyRepository.findStudentId(memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private String describe(Target target) {
    return TIME.format(target.startedAt()) + "에 시작한 기록";
  }
}
