package com.twinfang.sejongcampus.competency.application.service;

import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse.Ranking;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse.Result;
import com.twinfang.sejongcampus.competency.core.Competency;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class CompetencyService {

  // 이보다 적으면 순위가 뜻이 없고 누구의 점수인지 짐작할 수 있다
  private static final int MIN_MEMBERS_FOR_RANKING = 5;

  private final MemberService memberService;
  private final MemberRepository memberRepository;

  @Transactional
  public void consent(UUID memberId) {
    memberService.getMember(memberId).consentCompetency();
  }

  // 점수를 받는 사이에 탈퇴했거나 동의하지 않은 회원이면 버린다
  @Transactional
  public void save(UUID memberId, Competency competency) {
    memberRepository.findById(memberId)
        .filter(member -> member.getCompetencyConsentedAt() != null)
        .ifPresent(member -> member.updateCompetency(competency));
  }

  @Transactional(readOnly = true)
  public CompetencyResponse getCompetency(UUID memberId) {
    Member member = memberService.getMember(memberId);
    Competency competency = member.getCompetency();
    Result result = competency == null ? null
        : new Result(competency.total(), competency.scores(), member.getCompetencyFetchedAt(), rank(competency.total()));
    return new CompetencyResponse(member.getCompetencyConsentedAt() != null, result);
  }

  private Ranking rank(int total) {
    List<Integer> totals = memberRepository.findCompetencyTotals();
    if (totals.size() < MIN_MEMBERS_FOR_RANKING) {
      return null;
    }
    List<Integer> higher = totals.stream().filter(other -> other > total).toList();
    int topPercent = (int) Math.ceil((higher.size() + 1) * 100.0 / totals.size());
    Integer gapToNext = higher.stream().min(Integer::compare).map(next -> next - total).orElse(null);
    return new Ranking(topPercent, totals.size(), gapToNext);
  }
}
