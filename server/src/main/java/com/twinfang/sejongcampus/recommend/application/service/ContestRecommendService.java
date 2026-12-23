package com.twinfang.sejongcampus.recommend.application.service;

import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNotice;
import com.twinfang.sejongcampus.activity.infrastructure.repository.SavedNoticeRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.recommend.application.dto.response.ContestRecommendationResponse;
import com.twinfang.sejongcampus.recommend.infrastructure.repository.ContestRepository;
import com.twinfang.sejongcampus.recommend.infrastructure.repository.ContestRepository.MatchedContest;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 워커 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Service
@RequiredArgsConstructor
public class ContestRecommendService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int LIMIT = 5;
  // 같은 공모전이 두 번 올라온 것을 빼도 LIMIT만큼 남게 넉넉히 찾는다
  private static final int CANDIDATE_LIMIT = 15;

  private final MemberService memberService;
  private final SavedNoticeRepository savedNoticeRepository;
  private final NoticeRepository noticeRepository;
  private final ContestRepository contestRepository;
  private final WorkerClient workerClient;

  public List<ContestRecommendationResponse> getContests(UUID memberId) {
    Member member = memberService.getMember(memberId);
    LocalDate today = LocalDate.now(SEOUL);
    List<MatchedContest> contests = contestRepository.findNearest(workerClient.embed(describe(member)), today, CANDIDATE_LIMIT);
    Map<UUID, Notice> notices = noticeRepository.findAllById(contests.stream().map(MatchedContest::noticeId).toList()).stream()
        .collect(Collectors.toMap(Notice::getId, Function.identity()));
    Set<UUID> saved = savedNoticeRepository.findAllWithNotice(memberId).stream()
        .map(SavedNotice::getNoticeId)
        .collect(Collectors.toSet());
    Set<String> titles = new HashSet<>();
    return contests.stream()
        .filter(contest -> titles.add(notices.get(contest.noticeId()).getTitle().replaceAll("\\s", "")))
        .limit(LIMIT)
        .map(contest -> new ContestRecommendationResponse(NoticeSummaryResponse.from(notices.get(contest.noticeId())),
            saved.contains(contest.noticeId()), why(member, contest, notices.get(contest.noticeId()).getApplyEnd(), today)))
        .toList();
  }

  private String describe(Member member) {
    return member.getMajor() + " " + member.getCareerGoal() + " 공모전";
  }

  private String why(Member member, MatchedContest contest, LocalDate applyEnd, LocalDate today) {
    String basis = member.getCareerGoal().isBlank() ? "내 전공과" : "내 전공, 희망 진로와";
    String field = contest.field() == null ? "" : contest.field() + " ";
    String reason = basis + " 가까운 " + field + "공모전이에요.";
    if (applyEnd == null) {
      return reason;
    }
    long daysLeft = ChronoUnit.DAYS.between(today, applyEnd);
    return reason + (daysLeft == 0 ? " 오늘 마감이에요." : " 마감이 " + daysLeft + "일 남았어요.");
  }
}
