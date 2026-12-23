package com.twinfang.sejongcampus.recommend.application.service;

import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.AcademicStanding;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ConditionType;
import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.analysis.infrastructure.repository.NoticeAnalysisRepository;
import com.twinfang.sejongcampus.eligibility.core.ConditionResult;
import com.twinfang.sejongcampus.eligibility.core.Eligibility;
import com.twinfang.sejongcampus.eligibility.core.EligibilityJudge;
import com.twinfang.sejongcampus.eligibility.core.Verdict;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.application.service.NoticeService;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 추천과 내 활동이 같이 쓰는 후보: 신청이 열려 있고, 분석됐고, 지원 대상이 아니라고 판정되지 않은 내 학과가 볼 공지
@Service
@RequiredArgsConstructor
class CandidateService {

  private final NoticeService noticeService;
  private final AcademicService academicService;
  private final NoticeAnalysisRepository analysisRepository;

  record Candidate(NoticeSummaryResponse notice, AnalysisResult analysis, Eligibility eligibility) {

    // 내 학과와 견줘 확정하지 못한 학과 조건 때문에만 확인이 필요한 공지. 다른 학과 전용일 수 있어 추천하지 않는다
    boolean isOtherDepartment() {
      return eligibility.verdict() == Verdict.CHECK && eligibility.programs().stream()
          .filter(program -> program.verdict() == Verdict.CHECK)
          .allMatch(program -> program.conditions().stream().anyMatch(condition -> condition.type() == ConditionType.DEPARTMENT
              && condition.result() == ConditionResult.UNKNOWN && condition.basis() != null));
    }

    // 지원할 가능성이 남은 프로그램이 모두 학사과정을 받지 않는 공지. 회원에게 과정 값이 없어 누구에게도 추천하지 않는다
    boolean isGraduateOnly() {
      List<AnalysisResult.Program> programs = analysis.programs();
      List<Eligibility.Program> judged = eligibility.programs();
      // 판정은 조건이 없는 프로그램을 뺀다. 수가 다르면 제한 없는 프로그램이 있는 것이고, 같으면 순서도 같다
      return !programs.isEmpty() && programs.size() == judged.size() && IntStream.range(0, programs.size())
          .filter(i -> judged.get(i).verdict() != Verdict.NOT_ELIGIBLE)
          .allMatch(i -> programs.get(i).conditions().stream().anyMatch(condition -> condition.type() == ConditionType.DEGREE
              && condition.degrees() != null && !condition.degrees().isEmpty() && !condition.degrees().contains("학사")));
    }
  }

  // 마감이 가까운 순서다. 다른 학과 전용일 수 있는 공지도 들어 있다(복수전공을 넣으면 풀리는 수를 세야 한다)
  List<Candidate> findCandidates(Member member) {
    List<NoticeSummaryResponse> open = noticeService.getAllOpenNotices(member.getMajor());
    Map<UUID, NoticeAnalysis> analyses = analysisRepository.findByNoticeIdIn(open.stream().map(NoticeSummaryResponse::id).toList())
        .stream()
        .collect(Collectors.toMap(NoticeAnalysis::getNoticeId, Function.identity()));
    AcademicStanding standing = academicService.getStanding(member.getId());
    return open.stream()
        .filter(notice -> analyses.containsKey(notice.id()))
        .map(notice -> {
          AnalysisResult analysis = analyses.get(notice.id()).getResult();
          return new Candidate(notice, analysis, EligibilityJudge.judge(member, standing, analysis));
        })
        .filter(candidate -> candidate.eligibility().verdict() != Verdict.NOT_ELIGIBLE)
        .toList();
  }
}
