package com.twinfang.sejongcampus.eligibility.application.service;

import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNoticeId;
import com.twinfang.sejongcampus.activity.infrastructure.repository.SavedNoticeRepository;
import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.analysis.infrastructure.repository.NoticeAnalysisRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.eligibility.application.dto.response.EligibilityResponse;
import com.twinfang.sejongcampus.eligibility.core.Eligibility;
import com.twinfang.sejongcampus.eligibility.core.EligibilityJudge;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class EligibilityService {

  private final MemberService memberService;
  private final AcademicService academicService;
  private final NoticeRepository noticeRepository;
  private final NoticeAnalysisRepository noticeAnalysisRepository;
  private final SavedNoticeRepository savedNoticeRepository;

  public EligibilityResponse getEligibility(UUID memberId, UUID noticeId) {
    Member member = memberService.getMember(memberId);
    if (!noticeRepository.existsById(noticeId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    boolean saved = savedNoticeRepository.existsById(new SavedNoticeId(memberId, noticeId));
    Optional<NoticeAnalysis> analysis = noticeAnalysisRepository.findByNoticeId(noticeId);
    Eligibility eligibility = analysis
        .map(found -> EligibilityJudge.judge(member, academicService.getStanding(memberId), found.getResult()))
        .orElseGet(() -> new Eligibility(null, List.of()));
    return new EligibilityResponse(saved, analysis.isPresent(), eligibility.verdict(), eligibility.programs());
  }
}
