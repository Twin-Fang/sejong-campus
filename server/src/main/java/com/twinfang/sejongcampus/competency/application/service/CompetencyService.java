package com.twinfang.sejongcampus.competency.application.service;

import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse.Average;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse.Base;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse.Ranking;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse.Result;
import com.twinfang.sejongcampus.competency.core.Competency;
import com.twinfang.sejongcampus.competency.core.Competency.Score;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class CompetencyService {

  // 이보다 적으면 순위와 평균이 뜻이 없고 누구의 점수인지 짐작할 수 있다
  private static final int MIN_MEMBERS_TO_COMPARE = 5;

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
    boolean consented = member.getCompetencyConsentedAt() != null;
    Competency competency = member.getCompetency();
    if (competency == null) {
      return new CompetencyResponse(consented, null);
    }
    List<Member> scored = memberRepository.findByCompetencyTotalIsNotNull();
    return new CompetencyResponse(consented, new Result(competency.total(), competency.scores(),
        member.getCompetencyFetchedAt(), rank(competency.total(), scored), averages(member, scored)));
  }

  private Ranking rank(int total, List<Member> scored) {
    if (scored.size() < MIN_MEMBERS_TO_COMPARE) {
      return null;
    }
    List<Integer> higher = scored.stream().map(Member::getCompetencyTotal).filter(other -> other > total).toList();
    int topPercent = (int) Math.ceil((higher.size() + 1) * 100.0 / scored.size());
    Integer gapToNext = higher.stream().min(Integer::compare).map(next -> next - total).orElse(null);
    return new Ranking(topPercent, scored.size(), gapToNext);
  }

  private List<Average> averages(Member member, List<Member> scored) {
    return Stream.of(
            average(Base.ALL, scored),
            average(Base.MAJOR, sameGroup(scored, Member::getMajor, member)),
            average(Base.GRADE, sameGroup(scored, Member::getGrade, member)))
        .filter(average -> average.memberCount() >= MIN_MEMBERS_TO_COMPARE)
        .toList();
  }

  // 학과나 학년을 모르는 회원끼리 한 무리로 묶지 않는다
  private List<Member> sameGroup(List<Member> scored, Function<Member, String> group, Member member) {
    String mine = group.apply(member);
    return mine == null ? List.of() : scored.stream().filter(other -> mine.equals(group.apply(other))).toList();
  }

  private Average average(Base base, List<Member> members) {
    return new Average(base, members.size(), members.stream()
        .flatMap(member -> member.getCompetency().scores().stream())
        .collect(Collectors.groupingBy(Score::name, Collectors.averagingInt(Score::mine))));
  }
}
