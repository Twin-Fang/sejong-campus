package com.twinfang.sejongcampus.recommend.application.service;

import com.twinfang.sejongcampus.activity.infrastructure.repository.SavedNoticeRepository;
import com.twinfang.sejongcampus.eligibility.core.Eligibility;
import com.twinfang.sejongcampus.eligibility.core.Verdict;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.recommend.application.dto.response.RecommendationResponse;
import com.twinfang.sejongcampus.recommend.application.service.CandidateService.Candidate;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class RecommendService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int LIMIT = 5;
  private static final int INTEREST_SCORE = 5;
  private static final int ELIGIBLE_SCORE = 3;
  private static final int CLOSING_SCORE = 2;
  private static final int CLOSING_DAYS = 7;

  private final MemberService memberService;
  private final CandidateService candidateService;
  private final SavedNoticeRepository savedNoticeRepository;

  private record Scored(Candidate candidate, int score, String why) {
  }

  // 여러 게시판에 올라온 같은 공지는 이 값이 모두 같다
  private record PostKey(String title, LocalDate postedAt, LocalDate applyEnd) {

    private static PostKey from(NoticeSummaryResponse notice) {
      return new PostKey(notice.title().strip(), notice.postedAt(), notice.applyEnd());
    }
  }

  public List<RecommendationResponse> getRecommendations(UUID memberId) {
    Member member = memberService.getMember(memberId);
    Set<UUID> saved = savedNoticeRepository.findAllWithNotice(memberId).stream()
        .map(row -> row.getNoticeId())
        .collect(Collectors.toSet());
    LocalDate today = LocalDate.now(SEOUL);
    Set<PostKey> seen = new HashSet<>();
    // 정렬이 안정적이라 점수가 같으면 후보의 순서(마감이 가까운 순, 최신순)가 남는다
    return candidateService.findCandidates(member).stream()
        .filter(candidate -> !candidate.isOtherDepartment() && !candidate.isGraduateOnly())
        // 추천할 근거가 있는 것만 남긴다. 조건이 맞는지 모르고 관심 분야도 아닌 공지는 추천하지 않는다
        .filter(candidate -> candidate.eligibility().verdict() == Verdict.ELIGIBLE
            || member.getInterests().contains(candidate.notice().category()))
        .map(candidate -> score(member, candidate, today))
        .sorted(Comparator.comparingInt(Scored::score).reversed())
        .filter(scored -> seen.add(PostKey.from(scored.candidate().notice())))
        .limit(LIMIT)
        .map(scored -> toResponse(scored, saved))
        .toList();
  }

  // 점수에 쓴 이유만 why에 적는다
  private Scored score(Member member, Candidate candidate, LocalDate today) {
    boolean interested = member.getInterests().contains(candidate.notice().category());
    boolean eligible = candidate.eligibility().verdict() == Verdict.ELIGIBLE;
    Long left = candidate.notice().applyEnd() == null ? null : ChronoUnit.DAYS.between(today, candidate.notice().applyEnd());
    Long closingIn = left != null && left <= CLOSING_DAYS ? left : null;
    int score = (interested ? INTEREST_SCORE : 0) + (eligible ? ELIGIBLE_SCORE : 0) + (closingIn == null ? 0 : CLOSING_SCORE);
    String interest = interested ? "관심 분야인 " + candidate.notice().category().getLabel() + " 공지" : null;
    return new Scored(candidate, score, sentence(interest, eligible, closingIn));
  }

  private String sentence(String interest, boolean eligible, Long daysLeft) {
    String closing = daysLeft == null ? null : daysLeft == 0 ? "오늘 마감이에요" : "마감이 " + daysLeft + "일 남았어요";
    List<String> clauses = new ArrayList<>();
    if (interest != null) {
      clauses.add(interest + (eligible || closing != null ? "이고" : "예요"));
    }
    if (eligible) {
      clauses.add(closing != null ? "지원 조건이 맞고" : "지원 조건이 맞아요");
    }
    if (closing != null) {
      clauses.add(closing);
    }
    return String.join(", ", clauses) + ".";
  }

  private RecommendationResponse toResponse(Scored scored, Set<UUID> saved) {
    Candidate candidate = scored.candidate();
    Verdict verdict = candidate.eligibility().verdict();
    List<Eligibility.Condition> conditions = candidate.eligibility().programs().stream()
        .filter(program -> program.verdict() == verdict)
        .findFirst()
        .map(Eligibility.Program::conditions)
        .orElseGet(List::of);
    // 조건이 없는 공지는 지원할 수 있다고 말할 수 없어 확인이 필요하다고 준다
    return new RecommendationResponse(candidate.notice(), saved.contains(candidate.notice().id()),
        verdict == null ? Verdict.CHECK : verdict, scored.why(), conditions);
  }
}
