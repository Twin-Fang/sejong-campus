package com.twinfang.sejongcampus.mission.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.mission.application.dto.MissionBoardResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionBoardResponse.Milestone;
import com.twinfang.sejongcampus.mission.application.dto.MissionBoardResponse.Streak;
import com.twinfang.sejongcampus.mission.application.dto.MissionClaimResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionResponse;
import com.twinfang.sejongcampus.mission.core.MissionEvent;
import com.twinfang.sejongcampus.mission.core.MissionState;
import com.twinfang.sejongcampus.mission.infrastructure.repository.MissionEventRepository;
import com.twinfang.sejongcampus.mission.infrastructure.repository.MissionRepository;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.BooleanSupplier;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class MissionService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int STREAK_CYCLE = 30;
  private static final int CODE_TRY_LIMIT = 5;
  private static final Duration ENDED_VISIBLE = Duration.ofDays(7);
  private static final String STREAK_PREFIX = "streak-";

  private final CreditService creditService;
  private final SettingService settingService;
  private final MemberRepository memberRepository;
  private final MissionRepository missionRepository;
  private final MissionEventRepository eventRepository;

  // 화면에 보일 미션 하나와, 받을 때 남길 기록
  private record Mission(MissionResponse view, CreditHistoryType type, String claimKey, UUID eventId) {
  }

  private record Missions(int streakDays, int cycleDay, List<Milestone> milestones, List<Mission> streak,
      List<Mission> daily, List<Mission> once, List<Mission> events) {

    List<Mission> ready() {
      return List.of(daily, once, streak, events).stream()
          .flatMap(List::stream)
          .filter(mission -> mission.view().state() == MissionState.READY)
          .toList();
    }
  }

  /** 이벤트 페이지에 보일 크레딧 이벤트. 아직 열리지 않은 것은 state가 ENDED다. soldOut은 줄 수 있는 만큼 모두 나갔다는 뜻이다 */
  public record ListedEvent(MissionEvent event, MissionState state, boolean soldOut) {
  }

  @Transactional(readOnly = true)
  public List<ListedEvent> getListedEvents(UUID memberId, Instant endedSince) {
    return findListedEvents(memberId, missionRepository.findClaimedKeys(creditService.missionClaimer(findMember(memberId))), endedSince);
  }

  public Optional<MissionEvent> findEvent(UUID id) {
    return eventRepository.find(id);
  }

  @Transactional
  public MissionBoardResponse getBoard(UUID memberId) {
    Member member = findMember(memberId);
    // 오늘 처음이면 출석을 남기고 일일 보상을 준다
    creditService.visit(member);
    return toBoard(member);
  }

  // 끝냈는지는 여기서 다시 확인한다. visit이 지갑을 잠가서 동시에 불러도 차례로 처리된다
  @Transactional
  public MissionClaimResponse claim(UUID memberId, String id) {
    Member member = findMember(memberId);
    creditService.visit(member);
    String claimer = creditService.missionClaimer(member);
    int total = 0;
    for (Mission mission : load(member).ready()) {
      if (id != null && !mission.view().id().equals(id)) {
        continue;
      }
      int amount = mission.view().amount();
      BooleanSupplier once = () -> isAvailable(mission.eventId())
          && missionRepository.recordClaim(claimer, mission.claimKey(), amount, mission.eventId());
      if (creditService.earnOnce(member, mission.type(), amount, mission.view().title(), once)) {
        total += amount;
      }
    }
    return new MissionClaimResponse(total, toBoard(member));
  }

  @Transactional
  public void openLink(UUID memberId, UUID eventId) {
    findOpenEvent(eventId);
    eventRepository.markDone(eventId, memberId);
  }

  // 틀린 횟수가 되돌아가지 않게 트랜잭션으로 묶지 않는다
  public void enterCode(UUID memberId, UUID eventId, String code) {
    MissionEvent event = findOpenEvent(eventId);
    if (event.code() == null) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    int tried = eventRepository.countTry(eventId, memberId, CODE_TRY_LIMIT);
    if (tried > CODE_TRY_LIMIT) {
      throw new CustomException(ErrorCode.MISSION_CODE_LOCKED);
    }
    if (!event.code().equalsIgnoreCase(code.strip())) {
      if (tried == CODE_TRY_LIMIT) {
        throw new CustomException(ErrorCode.MISSION_CODE_LOCKED);
      }
      throw new CustomException(ErrorCode.MISSION_CODE_WRONG,
          "코드가 달라요. " + (CODE_TRY_LIMIT - tried) + "번 더 넣을 수 있어요.");
    }
    eventRepository.markDone(eventId, memberId);
  }

  private boolean isAvailable(UUID eventId) {
    if (eventId == null) {
      return true;
    }
    eventRepository.lock(eventId);
    return eventRepository.find(eventId)
        .filter(event -> event.isOpen(Instant.now()) && eventRepository.countClaims(eventId) < event.claimLimit())
        .isPresent();
  }

  private MissionBoardResponse toBoard(Member member) {
    Missions missions = load(member);
    return new MissionBoardResponse(creditService.getStatus(member.getId()).balance(),
        missions.ready().stream().mapToInt(mission -> mission.view().amount()).sum(),
        new Streak(missions.streakDays(), missions.cycleDay(), missions.milestones()),
        views(missions.daily()), views(missions.once()), views(missions.events()));
  }

  private Missions load(Member member) {
    UUID memberId = member.getId();
    LocalDate today = LocalDate.now(SEOUL);
    OffsetDateTime todayStart = today.atStartOfDay(SEOUL).toOffsetDateTime();
    Set<String> claimed = missionRepository.findClaimedKeys(creditService.missionClaimer(member));

    int streakDays = creditService.getStreakDays(member);
    int cycleDay = (streakDays - 1) % STREAK_CYCLE + 1;
    // 끊겼다 다시 채우거나 30일이 지나면 시작한 날이 달라져 다시 받을 수 있다
    LocalDate cycleStart = today.minusDays(cycleDay - 1L);
    List<Milestone> milestones = new ArrayList<>();
    List<Mission> streak = new ArrayList<>();
    addMilestone(milestones, streak, 3, SettingDefinition.CREDIT_STREAK_3_AMOUNT, cycleDay, cycleStart, claimed);
    addMilestone(milestones, streak, 7, SettingDefinition.CREDIT_STREAK_7_AMOUNT, cycleDay, cycleStart, claimed);
    addMilestone(milestones, streak, 14, SettingDefinition.CREDIT_STREAK_14_AMOUNT, cycleDay, cycleStart, claimed);
    addMilestone(milestones, streak, 30, SettingDefinition.CREDIT_STREAK_30_AMOUNT, cycleDay, cycleStart, claimed);

    List<Mission> daily = new ArrayList<>();
    int visitAmount = settingService.getInt(SettingDefinition.CREDIT_DAILY_AMOUNT);
    if (visitAmount > 0) {
      // 들어오기는 저절로 받는다
      daily.add(new Mission(new MissionResponse("visit", "오늘 들어오기", "들어오면 저절로 받아요", visitAmount,
          MissionState.CLAIMED, null, null, null), CreditHistoryType.DAILY, null, null));
    }
    String day = ":" + today;
    add(daily, "ask", "daily:ask" + day, "AI에게 질문하기", "한 번 물어보면 돼요",
        SettingDefinition.CREDIT_MISSION_QUESTION_AMOUNT, claimed, () -> missionRepository.askedSince(memberId, todayStart));
    add(daily, "save", "daily:save" + day, "공지 하나 저장하기", "마음에 드는 공지를 골라요",
        SettingDefinition.CREDIT_MISSION_SAVE_AMOUNT, claimed, () -> missionRepository.savedSince(memberId, todayStart));

    List<Mission> once = new ArrayList<>();
    add(once, "profile", "once:profile", "프로필 채우기", "한 줄 소개나 자기소개를 적어요",
        SettingDefinition.CREDIT_MISSION_PROFILE_AMOUNT, claimed, () -> hasProfile(member));
    add(once, "timetable", "once:timetable", "시간표 만들기", "이번 학기 수업을 넣어요",
        SettingDefinition.CREDIT_MISSION_TIMETABLE_AMOUNT, claimed, () -> missionRepository.hasTimetable(memberId));
    add(once, "review", "once:review", "첫 강의평 쓰기", "들은 수업을 알려 줘요",
        SettingDefinition.CREDIT_MISSION_REVIEW_AMOUNT, claimed, () -> missionRepository.hasReview(memberId));
    add(once, "courses", "once:courses", "내 과목 연결하기", "과제와 영상 마감을 모아 봐요",
        SettingDefinition.CREDIT_MISSION_COURSES_AMOUNT, claimed, () -> missionRepository.hasCourses(memberId));
    add(once, "friend", "once:friend", "첫 친구 만들기", "QR이나 이름으로 추가해요",
        SettingDefinition.CREDIT_MISSION_FRIEND_AMOUNT, claimed, () -> missionRepository.hasFriend(memberId));
    add(once, "feed", "once:feed", "피드에 첫 소식 올리기", "사진이나 스토리를 올려요",
        SettingDefinition.CREDIT_MISSION_FEED_AMOUNT, claimed, () -> missionRepository.hasFeed(memberId));
    add(once, "board", "once:board", "게시판에서 첫인사하기", "글이나 댓글을 하나 남겨요",
        SettingDefinition.CREDIT_MISSION_BOARD_AMOUNT, claimed, () -> missionRepository.hasBoardPost(memberId));
    add(once, "chat", "once:chat", "채팅에서 첫 메시지 보내기", "친구와 이야기를 나눠요",
        SettingDefinition.CREDIT_MISSION_CHAT_AMOUNT, claimed, () -> missionRepository.hasChat(memberId));
    add(once, "club", "once:club", "관심 동아리 저장하기", "마음에 드는 동아리를 골라요",
        SettingDefinition.CREDIT_MISSION_CLUB_AMOUNT, claimed, () -> missionRepository.hasSavedClub(memberId));

    return new Missions(streakDays, cycleDay, milestones, streak, daily, once, loadEvents(memberId, claimed));
  }

  private List<Mission> loadEvents(UUID memberId, Set<String> claimed) {
    Instant now = Instant.now();
    return findListedEvents(memberId, claimed, now.minus(ENDED_VISIBLE)).stream()
        .filter(listed -> !listed.event().startsAt().isAfter(now))
        .map(listed -> {
          MissionEvent event = listed.event();
          return new Mission(new MissionResponse(event.id().toString(), event.title(), event.description(), event.reward(),
              listed.state(), event.method(), event.url(), event.endsAt()), CreditHistoryType.EVENT, claimKey(event), event.id());
        })
        .toList();
  }

  private List<ListedEvent> findListedEvents(UUID memberId, Set<String> claimed, Instant endedSince) {
    Instant now = Instant.now();
    return eventRepository.findListed(memberId, endedSince).stream()
        .map(progress -> {
          MissionEvent event = progress.event();
          boolean soldOut = progress.claims() >= event.claimLimit();
          MissionState state = claimed.contains(claimKey(event)) ? MissionState.CLAIMED
              : !event.isOpen(now) ? MissionState.ENDED
              : soldOut ? MissionState.SOLD_OUT
              : progress.done() ? MissionState.READY : MissionState.TODO;
          return new ListedEvent(event, state, soldOut);
        })
        .toList();
  }

  private static String claimKey(MissionEvent event) {
    return "event:" + event.id();
  }

  private void addMilestone(List<Milestone> milestones, List<Mission> streak, int day, SettingDefinition setting,
      int cycleDay, LocalDate cycleStart, Set<String> claimed) {
    int amount = settingService.getInt(setting);
    if (amount == 0) {
      return;
    }
    String id = STREAK_PREFIX + day;
    String claimKey = "streak:" + cycleStart + ":" + day;
    MissionState state = claimed.contains(claimKey) ? MissionState.CLAIMED
        : cycleDay >= day ? MissionState.READY : MissionState.TODO;
    milestones.add(new Milestone(id, day, amount, state));
    streak.add(new Mission(new MissionResponse(id, day + "일 연속 출석", "", amount, state, null, null, null),
        CreditHistoryType.STREAK, claimKey, null));
  }

  private void add(List<Mission> missions, String id, String claimKey, String title, String description,
      SettingDefinition setting, Set<String> claimed, BooleanSupplier done) {
    int amount = settingService.getInt(setting);
    if (amount == 0) {
      return;
    }
    MissionState state = claimed.contains(claimKey) ? MissionState.CLAIMED
        : done.getAsBoolean() ? MissionState.READY : MissionState.TODO;
    missions.add(new Mission(new MissionResponse(id, title, description, amount, state, null, null, null),
        CreditHistoryType.MISSION, claimKey, null));
  }

  private boolean hasProfile(Member member) {
    Introduction introduction = member.getIntroduction();
    return introduction != null && !(introduction.headline().isBlank() && introduction.about().isBlank());
  }

  private MissionEvent findOpenEvent(UUID eventId) {
    return eventRepository.find(eventId)
        .filter(event -> event.isOpen(Instant.now()))
        .orElseThrow(() -> new CustomException(ErrorCode.MISSION_EVENT_CLOSED));
  }

  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
  }

  private List<MissionResponse> views(List<Mission> missions) {
    return missions.stream().map(Mission::view).toList();
  }
}
