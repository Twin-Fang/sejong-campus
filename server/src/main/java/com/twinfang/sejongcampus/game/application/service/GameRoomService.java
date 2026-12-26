package com.twinfang.sejongcampus.game.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.game.application.dto.request.GameRoomRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameSetupRequest;
import com.twinfang.sejongcampus.game.application.dto.response.GamePulseResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameRoomResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameRoomResponse.Participant;
import com.twinfang.sejongcampus.game.application.dto.response.GameRoomResponse.Spin;
import com.twinfang.sejongcampus.game.application.dto.response.GameStatusResponse;
import com.twinfang.sejongcampus.game.core.GameDealer;
import com.twinfang.sejongcampus.game.core.GameResult;
import com.twinfang.sejongcampus.game.core.GameResult.Food;
import com.twinfang.sejongcampus.game.core.GameSetup;
import com.twinfang.sejongcampus.game.core.GameSetup.WheelItem;
import com.twinfang.sejongcampus.game.core.GameType;
import com.twinfang.sejongcampus.game.core.MoneyText;
import com.twinfang.sejongcampus.game.infrastructure.repository.AdminGameRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository.ParticipantRow;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository.RoomRow;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository.SpinRow;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 같이 하는 방. 바꾸는 일은 모두 방을 잠근 뒤에 해서 서버가 둘이어도 한 번에 하나씩 이루어진다 */
@Service
@RequiredArgsConstructor
@Transactional
public class GameRoomService {

  // 비슷하게 보이는 0과 O, 1과 I와 L은 뺀다
  private static final String CODE_LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
  private static final int CODE_LENGTH = 4;
  // 화면은 1초마다 방이 바뀌었는지 묻는다. 모두가 알게 된 뒤에 함께 움직이기 시작한다
  private static final long SPIN_LEAD_MILLIS = 1500;
  private static final int MIN_CHOICES = 2;

  private final GameRoomRepository roomRepository;
  private final AdminGameRepository adminGameRepository;
  private final GameFoodService foodService;
  private final GameWatchers watchers;
  private final CommunityRestrictionService restrictionService;
  private final SecureRandom random = new SecureRandom();

  @Transactional(readOnly = true)
  public List<GameStatusResponse> getGames() {
    Set<GameType> disabled = adminGameRepository.findDisabled();
    return Arrays.stream(GameType.values()).map(it -> new GameStatusResponse(it, !disabled.contains(it), it.getCapacity())).toList();
  }

  public UUID create(UUID memberId, GameRoomRequest request) {
    restrictionService.requireWritable(memberId);
    requireEnabled(request.game());
    requireNoMoney(Stream.concat(Stream.of(request.name(), request.nickname()), request.setup().texts()));
    UUID id = Stream.generate(this::newCode)
        .map(code -> roomRepository.create(code, request.name().strip(), request.game(), request.setup(), memberId))
        .flatMap(Optional::stream).findFirst().orElseThrow();
    roomRepository.join(id, memberId, request.nickname().strip());
    return id;
  }

  @Transactional(readOnly = true)
  public UUID findByCode(String code) {
    return roomRepository.findOpenByCode(code.strip().toUpperCase()).orElseThrow(() -> new CustomException(ErrorCode.GAME_CODE_NOT_FOUND));
  }

  /** memberId가 null이면 로그인하지 않은 사람이다 */
  @Transactional(readOnly = true)
  public GameRoomResponse getRoom(UUID id, UUID memberId) {
    RoomRow room = requireRoom(id);
    List<ParticipantRow> people = roomRepository.findParticipants(id);
    boolean host = isHost(people, memberId);
    boolean joined = memberId != null && people.stream().anyMatch(it -> it.memberId().equals(memberId));
    if (room.closed()) {
      return new GameRoomResponse(id, null, null, room.game(), room.version(), true, host ? room.closeReason() : null, joined, host, 0, List.of(),
          null, 0, null, List.of(), room.now());
    }
    Optional<SpinRow> last = roomRepository.findLastSpin(id);
    return new GameRoomResponse(id, joined ? room.code() : null, room.name(), room.game(), room.version(), false, null, joined, host,
        watchers.see(id, null),
        people.stream().map(it -> new Participant(it.id(), it.name(), it == people.getFirst(), it.memberId().equals(memberId))).toList(),
        room.setup(), last.map(SpinRow::number).orElse(0),
        last.filter(it -> !room.resultCleared()).map(it -> toSpin(it, room)).orElse(null), roomRepository.findHistory(id), room.now());
  }

  @Transactional(readOnly = true)
  public GamePulseResponse getPulse(UUID id, UUID watcherId) {
    return roomRepository.findPulse(id, watchers.see(id, watcherId)).orElseThrow(this::notFound);
  }

  /** 이미 들어와 있으면 그대로 둔다 */
  public void join(UUID id, UUID memberId, String nickname) {
    restrictionService.requireWritable(memberId);
    roomRepository.lock(id);
    RoomRow room = requireOpen(id);
    List<ParticipantRow> people = roomRepository.findParticipants(id);
    if (people.stream().anyMatch(it -> it.memberId().equals(memberId))) {
      return;
    }
    String name = nickname.strip();
    requireNoMoney(Stream.of(name));
    if (people.size() >= room.game().getCapacity()) {
      throw new CustomException(ErrorCode.GAME_ROOM_FULL);
    }
    if (people.stream().anyMatch(it -> it.name().equals(name))) {
      throw new CustomException(ErrorCode.GAME_NAME_TAKEN);
    }
    roomRepository.join(id, memberId, name);
    roomRepository.touch(id);
  }

  public void leave(UUID id, UUID memberId) {
    roomRepository.lock(id);
    roomRepository.leave(id, memberId);
    roomRepository.touch(id);
  }

  /** 게임이나 항목을 바꾼다. 지금 보이던 결과는 치운다 */
  public void changeSetup(UUID id, UUID memberId, GameSetupRequest request) {
    roomRepository.lock(id);
    RoomRow room = requireOpen(id);
    List<ParticipantRow> people = requireHost(id, memberId);
    requireStopped(id, room);
    requireNoMoney(request.setup().texts());
    if (request.game() != room.game()) {
      requireEnabled(request.game());
      if (people.size() > request.game().getCapacity()) {
        throw new CustomException(ErrorCode.GAME_TOO_MANY_PEOPLE,
            request.game().getLabel() + "는 " + request.game().getCapacity() + "명까지 함께할 수 있어요. 사람이 줄면 바꿔 주세요.");
      }
    }
    roomRepository.changeSetup(id, request.game(), request.setup());
  }

  /** 여기서 정한 결과는 바꿀 수 없다. 방장의 화면에 보이던 뒤로 이미 돌렸으면 아무것도 하지 않아, 여러 번 눌러도 한 번만 돌린다 */
  public void spin(UUID id, UUID memberId, int seenCount) {
    restrictionService.requireWritable(memberId);
    roomRepository.lock(id);
    RoomRow room = requireOpen(id);
    List<ParticipantRow> people = requireHost(id, memberId);
    int count = roomRepository.findLastSpin(id).map(SpinRow::number).orElse(0);
    if (count != seenCount) {
      return;
    }
    requireStopped(id, room);
    requireEnabled(room.game());
    GameResult result = decide(room, people.stream().map(ParticipantRow::name).toList());
    roomRepository.spin(id, count + 1, room.game(), result, SPIN_LEAD_MILLIS);
  }

  public void report(UUID id, UUID memberId, ReportRequest request) {
    requireRoom(id);
    roomRepository.report(id, memberId, request.reason().name(), request.detail() == null ? "" : request.detail().strip());
  }

  @Scheduled(initialDelayString = "PT2M", fixedDelayString = "PT1H")
  public void deleteOld() {
    roomRepository.deleteOld();
  }

  RoomRow requireOpen(UUID id) {
    RoomRow room = requireRoom(id);
    if (room.closed()) {
      throw new CustomException(ErrorCode.GAME_ROOM_CLOSED);
    }
    return room;
  }

  void requireJoined(UUID id, UUID memberId) {
    if (roomRepository.findParticipants(id).stream().noneMatch(it -> it.memberId().equals(memberId))) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }

  private GameResult decide(RoomRow room, List<String> names) {
    GameSetup setup = room.setup();
    return switch (room.game()) {
      case LUNCH -> {
        List<Food> foods = foodService.findCandidates(setup.lunch());
        requireChoices(foods.size(), "고를 음식을 두 가지 이상 남겨 주세요.");
        yield GameDealer.lunch(foods);
      }
      case LADDER -> {
        requireChoices(names.size(), "두 명부터 탈 수 있어요. 친구를 불러 주세요.");
        List<String> outcomes = setup.ladder().outcomes();
        yield GameDealer.ladder(names, IntStream.range(0, names.size()).mapToObj(i -> i < outcomes.size() ? outcomes.get(i).strip() : GameDealer.PASS).toList());
      }
      case WHEEL -> {
        List<WheelItem> items = setup.wheel().people() ? names.stream().map(name -> new WheelItem(name, 1)).toList() : setup.wheel().items();
        requireChoices(items.size(), "두 명부터 돌릴 수 있어요. 친구를 부르거나 항목을 적어 주세요.");
        yield GameDealer.wheel(items);
      }
    };
  }

  private Spin toSpin(SpinRow spin, RoomRow room) {
    boolean started = !room.now().isBefore(spin.startsAt());
    return new Spin(spin.number(), spin.game(), spin.startsAt(), spin.endsAt(), started ? spin.result() : null);
  }

  private RoomRow requireRoom(UUID id) {
    return roomRepository.find(id).orElseThrow(this::notFound);
  }

  private List<ParticipantRow> requireHost(UUID id, UUID memberId) {
    List<ParticipantRow> people = roomRepository.findParticipants(id);
    if (!isHost(people, memberId)) {
      throw new CustomException(ErrorCode.GAME_HOST_ONLY);
    }
    return people;
  }

  private boolean isHost(List<ParticipantRow> people, UUID memberId) {
    return !people.isEmpty() && people.getFirst().memberId().equals(memberId);
  }

  private void requireStopped(UUID id, RoomRow room) {
    if (roomRepository.findLastSpin(id).filter(it -> it.endsAt().isAfter(room.now())).isPresent()) {
      throw new CustomException(ErrorCode.GAME_SPINNING);
    }
  }

  private void requireEnabled(GameType game) {
    if (adminGameRepository.findDisabled().contains(game)) {
      throw new CustomException(ErrorCode.GAME_OFF);
    }
  }

  private void requireChoices(int size, String message) {
    if (size < MIN_CHOICES) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, message);
    }
  }

  private void requireNoMoney(Stream<String> texts) {
    if (texts.anyMatch(MoneyText::matches)) {
      throw new CustomException(ErrorCode.GAME_MONEY);
    }
  }

  private String newCode() {
    return random.ints(CODE_LENGTH, 0, CODE_LETTERS.length()).mapToObj(i -> String.valueOf(CODE_LETTERS.charAt(i))).collect(Collectors.joining());
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
