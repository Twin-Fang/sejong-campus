package com.twinfang.sejongcampus.member.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.member.application.dto.response.ReportedProfileResponse;
import com.twinfang.sejongcampus.member.application.dto.response.ReportedProfileResponse.Report;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.ProfileReportRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.ProfileReportRepository.ReportedMember;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class ProfileReportService {

  private final MemberService memberService;
  private final MemberRepository memberRepository;
  private final ProfileReportRepository profileReportRepository;
  private final AdminActionRepository adminActionRepository;

  public void report(UUID reportedMemberId, UUID memberId, ReportRequest request) {
    if (reportedMemberId.equals(memberId)) {
      throw new CustomException(ErrorCode.OWN_PROFILE);
    }
    memberService.getPublishedMember(reportedMemberId);
    profileReportRepository.create(reportedMemberId, memberId, request.reason(),
        request.detail() == null ? "" : request.detail().strip());
  }

  @Transactional(readOnly = true)
  public Page<ReportedProfileResponse> getReports(boolean open, int page, int size) {
    Page<ReportedMember> reported = profileReportRepository.find(open, PageRequest.of(page, size));
    List<UUID> memberIds = reported.map(ReportedMember::memberId).getContent();
    Map<UUID, Member> members = memberRepository.findAllById(memberIds).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
    Map<UUID, List<Report>> reports = profileReportRepository.findReports(memberIds);
    return reported.map(it -> toResponse(it, members.get(it.memberId()), reports.get(it.memberId())));
  }

  public void handle(UUID reportedMemberId, ReportAction action, String adminName) {
    requireReported(reportedMemberId);
    Member member = memberService.getMember(reportedMemberId);
    switch (action) {
      case HIDE -> member.changeProfileHidden(true);
      case RESTORE -> member.changeProfileHidden(false);
      case DISMISS -> {
      }
    }
    profileReportRepository.handle(reportedMemberId, adminName);
    adminActionRepository.insert(adminName, AdminActionType.valueOf("PROFILE_" + action), member.getStudentId(), "");
  }

  private void requireReported(UUID memberId) {
    if (!profileReportRepository.exists(memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private ReportedProfileResponse toResponse(ReportedMember reported, Member member, List<Report> reports) {
    return new ReportedProfileResponse(member.getId(), member.getStudentId(), member.getName(), member.getMajor(),
        member.getIntroduction(), member.getAvatar(), member.getPhotoUrl(), member.isProfileHidden(), reports, reported.handledAt(), reported.handledBy());
  }
}
