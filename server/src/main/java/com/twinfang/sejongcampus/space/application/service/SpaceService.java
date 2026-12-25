package com.twinfang.sejongcampus.space.application.service;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSessionStore;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.space.core.Companion;
import com.twinfang.sejongcampus.space.core.MySeat;
import com.twinfang.sejongcampus.space.core.MySpaces;
import com.twinfang.sejongcampus.space.core.ReadingRoom;
import com.twinfang.sejongcampus.space.core.ReadingRoomMap;
import com.twinfang.sejongcampus.space.core.SpaceDay;
import com.twinfang.sejongcampus.space.core.SpaceKind;
import com.twinfang.sejongcampus.space.core.SpaceKind.Group;
import com.twinfang.sejongcampus.space.core.SpaceReservation;
import com.twinfang.sejongcampus.space.core.SpaceRoom;
import com.twinfang.sejongcampus.space.core.SpaceSlot;
import com.twinfang.sejongcampus.space.infrastructure.client.SpaceClient;
import com.twinfang.sejongcampus.space.infrastructure.client.SpaceClient.Cell;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Function;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 예약은 DB에 저장하지 않고 볼 때마다 학교에서 읽는다
@Slf4j
@Service
@RequiredArgsConstructor
public class SpaceService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int DAYS_AHEAD = 7;
  private static final Duration CACHE_TTL = Duration.ofMinutes(1);
  // 방금 이은 접속으로도 본인 확인이 안 되면 비밀번호를 다시 받아도 소용없다
  private static final Duration JUST_CONNECTED = Duration.ofMinutes(1);

  private record Day(SpaceKind kind, LocalDate date) {
  }

  private record Table(Map<String, Map<LocalTime, Cell>> cells, Instant readAt) {
    boolean isFresh() {
      return readAt.plus(CACHE_TTL).isAfter(Instant.now());
    }
  }

  private record Cached<T>(T value, Instant readAt) {
    boolean isFresh() {
      return readAt.plus(CACHE_TTL).isAfter(Instant.now());
    }
  }

  private final SpaceClient spaceClient;
  private final SisSessionStore sisSessionStore;
  private final SchoolSessionService schoolSessionService;
  private final MemberService memberService;
  // 하루치를 읽는 데 학교에 5~6번 요청한다. 같은 날을 여럿이 봐도 1분에 한 번만 읽는다
  private final Map<Day, Table> tables = new ConcurrentHashMap<>();

  // 열람실도 여럿이 함께 보므로 1분에 한 번만 읽는다. 배치도의 열쇠는 열람실 번호다
  private final Map<Integer, Cached<ReadingRoomMap>> readingRoomMaps = new ConcurrentHashMap<>();
  private Cached<List<ReadingRoom>> readingRooms;

  public synchronized List<ReadingRoom> getReadingRooms() {
    if (readingRooms == null || !readingRooms.isFresh()) {
      readingRooms = new Cached<>(spaceClient.getReadingRooms(), Instant.now());
    }
    return readingRooms.value();
  }

  public ReadingRoomMap getReadingRoomMap(int id) {
    return readingRoomMaps.compute(id, (key, old) ->
        old != null && old.isFresh() ? old : new Cached<>(spaceClient.getReadingRoomMap(id), Instant.now())).value();
  }

  public MySeat getMySeat(UUID memberId) {
    return withSession(memberService.getMember(memberId), spaceClient::getMySeat);
  }

  public List<SpaceDay> getDays(SpaceKind kind) {
    LocalDate today = LocalDate.now(SEOUL);
    return IntStream.rangeClosed(0, DAYS_AHEAD).mapToObj(i -> SpaceDay.of(kind, today.plusDays(i))).toList();
  }

  public List<SpaceRoom> getRooms(SpaceKind kind, LocalDate date) {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    if (!isWithinWeek(date, now.toLocalDate())) {
      throw invalid("오늘부터 일주일 안에서 날짜를 골라 주세요.");
    }
    SpaceDay day = SpaceDay.of(kind, date);
    Map<String, Map<LocalTime, Cell>> cells = day.state() == SpaceDay.State.OPEN ? readTable(kind, date) : Map.of();
    return kind.getGroups().stream().flatMap(group -> group.rooms().stream().map(room -> new SpaceRoom(
        room, room, group.minPeople(), group.capacity(),
        cells.getOrDefault(room, Map.of()).keySet().stream()
            .filter(hour -> day.isBookableHour(hour, now.toLocalDate(), now.toLocalTime()))
            .sorted().map(LocalTime::toString).toList(),
        day.state() == SpaceDay.State.OPEN && !cells.containsKey(room)))).toList();
  }

  public MySpaces getReservations(UUID memberId) {
    Member member = memberService.getMember(memberId);
    return withSession(member, session -> spaceClient.getReservations(session, member.getStudentId()));
  }

  public SpaceReservation reserve(UUID memberId, SpaceSlot slot, List<Companion> companions) {
    Member member = memberService.getMember(memberId);
    check(slot, companions, member.getStudentId());
    // 신청자는 화면에서 받지 않고 로그인한 회원으로 채운다
    List<Companion> people = Stream.concat(Stream.of(new Companion(member.getStudentId(), member.getName())), companions.stream()).toList();
    return withSession(member, session -> {
      // 버튼을 두 번 눌러도 뒤의 요청은 앞의 예약을 보고 멈춘다
      synchronized (session) {
        try {
          return spaceClient.reserve(session, slot, people);
        } finally {
          tables.remove(new Day(slot.kind(), slot.date()));
        }
      }
    });
  }

  // 본인 내역에 있는 예약번호만 학교에 보낸다
  public void cancel(UUID memberId, String id) {
    Member member = memberService.getMember(memberId);
    withSession(member, session -> {
      synchronized (session) {
        SpaceReservation found = spaceClient.getReservations(session, member.getStudentId()).reservations().stream()
            .filter(it -> it.cancelable() && it.id().equals(id)).findFirst()
            .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "취소할 수 있는 예약을 찾지 못했어요. 내 예약을 다시 확인해 주세요."));
        try {
          spaceClient.cancel(session, member.getStudentId(), id);
        } finally {
          tables.remove(new Day(found.kind(), found.date()));
        }
        return null;
      }
    });
  }

  private Map<String, Map<LocalTime, Cell>> readTable(SpaceKind kind, LocalDate date) {
    tables.entrySet().removeIf(entry -> !entry.getValue().isFresh());
    return tables.compute(new Day(kind, date), (key, old) ->
        old != null && old.isFresh() ? old : new Table(spaceClient.findCells(kind, date), Instant.now())).cells();
  }

  private void check(SpaceSlot slot, List<Companion> companions, String studentId) {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    SpaceDay day = SpaceDay.of(slot.kind(), slot.date());
    if (!isWithinWeek(slot.date(), now.toLocalDate())) {
      throw invalid("오늘부터 일주일 안에서 날짜를 골라 주세요.");
    }
    if (!slot.startTimes().stream().allMatch(hour -> day.isBookableHour(hour, now.toLocalDate(), now.toLocalTime()))) {
      throw invalid("여는 시간 안에서 아직 시작하지 않은 시간을 골라 주세요.");
    }
    Group group = slot.kind().groupOf(slot.room());
    if (group == null) {
      throw invalid("방을 다시 골라 주세요.");
    }
    if (companions.stream().anyMatch(companion -> companion.studentId().equals(studentId))) {
      throw invalid("나는 이미 들어 있어요. 함께 쓸 사람에서 내 학번을 빼 주세요.");
    }
    int people = companions.size() + 1;
    if (people < group.minPeople() || people > group.capacity()) {
      throw invalid("나를 포함해 " + group.minPeople() + "명부터 " + group.capacity() + "명까지 쓸 수 있어요. 인원을 다시 확인해 주세요.");
    }
    if (companions.stream().map(Companion::studentId).distinct().count() < companions.size()) {
      throw invalid("같은 학번이 두 번 들어 있어요. 한 명만 남겨 주세요.");
    }
  }

  private static boolean isWithinWeek(LocalDate date, LocalDate today) {
    return !date.isBefore(today) && !date.isAfter(today.plusDays(DAYS_AHEAD));
  }

  private static CustomException invalid(String message) {
    return new CustomException(ErrorCode.INVALID_SPACE_REQUEST, message);
  }

  private <T> T withSession(Member member, Function<SisSession, T> work) {
    SisSession session = schoolSessionService.require(member.getStudentId());
    try {
      return work.apply(session);
    } catch (SpaceClient.NotSignedInException e) {
      if (session.connectedAt().plus(JUST_CONNECTED).isAfter(Instant.now())) {
        log.warn("방금 이은 포털 접속으로 학술정보원에 들어가지 못했습니다");
        throw new CustomException(ErrorCode.SPACE_UNAVAILABLE);
      }
      sisSessionStore.remove(member.getStudentId());
      throw new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED);
    }
  }
}
