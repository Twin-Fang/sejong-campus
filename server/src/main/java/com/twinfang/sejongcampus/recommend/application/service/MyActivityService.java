package com.twinfang.sejongcampus.recommend.application.service;

import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNotice;
import com.twinfang.sejongcampus.activity.infrastructure.repository.SavedNoticeRepository;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ConditionType;
import com.twinfang.sejongcampus.eligibility.core.ConditionResult;
import com.twinfang.sejongcampus.eligibility.core.Eligibility;
import com.twinfang.sejongcampus.eligibility.core.Verdict;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse.Group;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse.Item;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse.Kind;
import com.twinfang.sejongcampus.recommend.application.dto.response.MyActivityResponse.Unlocks;
import com.twinfang.sejongcampus.recommend.application.service.CandidateService.Candidate;
import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Predicate;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class MyActivityService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final MemberService memberService;
  private final CandidateService candidateService;
  private final SavedNoticeRepository savedNoticeRepository;
  private final NoticeRepository noticeRepository;

  public MyActivityResponse getActivity(UUID memberId) {
    Member member = memberService.getMember(memberId);
    List<SavedNotice> saves = savedNoticeRepository.findAllWithNotice(memberId);
    List<Candidate> candidates = candidateService.findCandidates(member);
    List<Candidate> mine = candidates.stream().filter(candidate -> !candidate.isOtherDepartment()).toList();
    int eligibleNow = (int) mine.stream().filter(candidate -> candidate.eligibility().verdict() == Verdict.ELIGIBLE).count();
    return new MyActivityResponse(eligibleNow, saves.size(), closingThisWeek(saves), unlocks(member, candidates, mine),
        groups(member, items(memberId, saves)));
  }

  // 저장한 공지 가운데 이번 주(서울 시간 월~일)에 마감하는 수
  private int closingThisWeek(List<SavedNotice> saves) {
    LocalDate monday = LocalDate.now(SEOUL).with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    LocalDate sunday = monday.plusDays(6);
    return (int) saves.stream()
        .filter(saved -> saved.getNotice().getSourceGoneAt() == null)
        .map(saved -> saved.getNotice().getApplyEnd())
        .filter(end -> end != null && !end.isBefore(monday) && !end.isAfter(sunday))
        .count();
  }

  // 저장과 열람이 모두 있으면 저장으로 한 번만 센다
  private List<Item> items(UUID memberId, List<SavedNotice> saves) {
    Map<UUID, Instant> views = new HashMap<>();
    savedNoticeRepository.findViews(memberId).forEach(view -> views.put(view.getNoticeId(), view.getViewedAt()));
    saves.forEach(saved -> views.remove(saved.getNoticeId()));
    Stream<Item> saved = saves.stream().map(row -> item(row.getNotice(), Kind.SAVED, row.getSavedAt()));
    Stream<Item> viewed = noticeRepository.findAllById(views.keySet()).stream()
        .map(notice -> item(notice, Kind.VIEWED, views.get(notice.getId())));
    return Stream.concat(saved, viewed).sorted(Comparator.comparing(Item::at).reversed()).toList();
  }

  private Item item(Notice notice, Kind kind, Instant at) {
    return new Item(NoticeSummaryResponse.from(notice), kind, at);
  }

  // 고른 분야는 비어 있어도 넣고, 고르지 않은 분야는 저장하거나 열어 본 것이 있을 때만 넣는다. 공지가 많은 분야가 먼저다
  private List<Group> groups(Member member, List<Item> items) {
    Map<Interest, List<Item>> byCategory = items.stream().collect(Collectors.groupingBy(item -> item.notice().category()));
    List<Interest> codes = new ArrayList<>(member.getInterests());
    Stream.of(Interest.values())
        .filter(code -> byCategory.containsKey(code) && !codes.contains(code))
        .forEach(codes::add);
    return codes.stream()
        .map(code -> {
          List<Item> notices = byCategory.getOrDefault(code, List.of());
          int saved = (int) notices.stream().filter(item -> item.kind() == Kind.SAVED).count();
          return new Group(code, code.getLabel(), member.getInterests().contains(code), saved, notices.size() - saved, notices);
        })
        .sorted(Comparator.comparingInt((Group group) -> group.notices().size()).reversed())
        .toList();
  }

  // 이미 적은 값은 0이다. 평점은 학교에서 받은 값으로도 판정하지 못한 공지만 센다. 복수전공은 학과가 맞지 않아 뺀 공지에서 센다
  private Unlocks unlocks(Member member, List<Candidate> candidates, List<Candidate> mine) {
    int gpa = member.getGpa() != null ? 0
        : count(mine, c -> hasUnknown(c, condition -> condition.type() == ConditionType.GPA && condition.basis() == null));
    int language = member.getLanguage() != null ? 0
        : count(mine, c -> hasCondition(c, condition -> condition.type() == ConditionType.LANGUAGE
            && condition.languages() != null
            && condition.languages().stream().anyMatch(score -> score.minScore() != null)));
    int secondMajor = member.getSecondMajor() != null ? 0
        : count(candidates, c -> hasUnknown(c,
            condition -> condition.type() == ConditionType.DEPARTMENT && condition.basis() != null));
    return new Unlocks(gpa, language, secondMajor);
  }

  private int count(List<Candidate> candidates, Predicate<Candidate> matches) {
    return (int) candidates.stream().filter(matches).count();
  }

  private boolean hasUnknown(Candidate candidate, Predicate<Eligibility.Condition> matches) {
    return candidate.eligibility().programs().stream()
        .flatMap(program -> program.conditions().stream())
        .anyMatch(condition -> condition.result() == ConditionResult.UNKNOWN && matches.test(condition));
  }

  private boolean hasCondition(Candidate candidate, Predicate<AnalysisResult.Condition> matches) {
    return candidate.analysis().programs().stream()
        .flatMap(program -> program.conditions().stream())
        .anyMatch(matches);
  }
}
