package com.twinfang.sejongcampus.quiz.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.game.application.service.GameWatchers;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizHostingResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizPulseResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRankResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResultResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResultSummaryResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRevealResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRevealResponse.Counts;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRoomResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRoomResponse.Player;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRoomResponse.Question;
import com.twinfang.sejongcampus.quiz.application.service.QuizNames.DisplayName;
import com.twinfang.sejongcampus.quiz.core.QuizKind;
import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.AnswerCount;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.MyAnswer;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.PlayerRow;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.RankRow;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.RoomRow;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 방과 지난 결과를 보여 준다. 정답, 해설, 고른 사람 수, 맞았는지는 끝난 문제(completedCount까지)의 것만 준다 */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class QuizViewService {

  private static final int MAX_RESULTS = 200;

  private final QuizRoomRepository roomRepository;
  private final GameWatchers watchers;
  private final FileService fileService;

  /** memberId가 null이면 로그인하지 않은 사람이다 */
  public QuizRoomResponse getRoom(UUID id, UUID memberId) {
    RoomRow room = requireRoom(id);
    boolean host = isHost(room, memberId);
    if (room.phase() == QuizPhase.CLOSED) {
      return new QuizRoomResponse(id, null, null, null, 0, room.nicknameAllowed(), room.hostPlays(), version(room), room.phase(),
          host ? room.closeReason() : null, host, false, room.round(), 0, 0, 0, false, null, null, null, null, null,
          room.closeReason() == null ? room.finishReason() : null, 0, null, room.now());
    }
    List<PlayerRow> players = roomRepository.findPlayers(id, room.round());
    boolean joined = players.stream().anyMatch(it -> it.memberId().equals(memberId));
    boolean reveal = room.phase() == QuizPhase.REVEAL;
    boolean finished = room.phase() == QuizPhase.FINISHED;
    String imagePath = "/api/quizzes/rooms/" + id;
    return new QuizRoomResponse(id, host || joined ? room.code() : null, room.name(), room.quizTitle(), room.questionCount(), room.nicknameAllowed(),
        room.hostPlays(), version(room), room.phase(), null, host, joined, room.round(), room.playerCount(), room.answeredCount(), watchers.see(id, null),
        room.hostConnected(), hostDeadline(room), room.phase() == QuizPhase.LOBBY ? toPlayers(room, players, memberId) : null,
        room.phase().isPlaying() ? toQuestion(room, memberId, imagePath) : null,
        reveal ? toReveals(room, memberId, imagePath, room.number(), true).getFirst() : null, reveal || finished ? toRanking(room, memberId, memberId == null) : null,
        finished ? room.finishReason() : null, room.completedCount(), finished ? toReveals(room, memberId, imagePath, 1, host) : null, room.now());
  }

  public QuizPulseResponse getPulse(UUID id, UUID watcherId) {
    RoomRow room = requireRoom(id);
    return new QuizPulseResponse(version(room), room.phase(), room.number(), room.playerCount(), room.answeredCount(), watchers.see(id, watcherId),
        room.hostConnected(), hostDeadline(room), room.now());
  }

  /** 방장의 화면이 부르는 pulse. 방장이 보고 있다는 것을 함께 적는다 */
  @Transactional
  public QuizPulseResponse getHostPulse(UUID id, UUID memberId) {
    if (!isHost(requireRoom(id), memberId)) {
      throw new CustomException(ErrorCode.QUIZ_HOST_ONLY);
    }
    if (roomRepository.seeHost(id, memberId)) {
      roomRepository.comeBack(id, memberId);
    }
    return getPulse(id, null);
  }

  public List<QuizHostingResponse> getHosting(UUID memberId) {
    return roomRepository.findHosting(memberId);
  }

  /** 이미 나온 문제의 사진만 준다 */
  public StoredFile getRoomImage(UUID id, int number) {
    RoomRow room = requireRoom(id);
    boolean showing = number == room.number() && (room.phase() == QuizPhase.QUESTION || room.phase() == QuizPhase.REVEAL);
    if (room.phase() == QuizPhase.CLOSED || !showing && number > room.completedCount()) {
      throw notFound();
    }
    return getImage(room, number);
  }

  public List<QuizResultSummaryResponse> getResults(UUID memberId) {
    return roomRepository.findResults(memberId, MAX_RESULTS);
  }

  public QuizResultResponse getResult(UUID id, int round, UUID memberId) {
    RoomRow room = requireResult(id, round, memberId);
    return new QuizResultResponse(id, round, room.name(), room.quizTitle(), isHost(room, memberId), room.finishedAt(), room.finishReason(),
        room.completedCount(), room.questionCount(), room.playerCount(), toRanking(room, memberId, false),
        toReveals(room, memberId, "/api/quizzes/results/" + id + "/" + round, 1, isHost(room, memberId)));
  }

  public StoredFile getResultImage(UUID id, int round, int number, UUID memberId) {
    RoomRow room = requireResult(id, round, memberId);
    if (number > room.completedCount()) {
      throw notFound();
    }
    return getImage(room, number);
  }

  /** 1위부터 순위와 이름을 준다 */
  List<String> findTop(RoomRow room, int limit) {
    return toRanking(room, null, false).stream().limit(limit)
        .map(it -> it.rank() + "위 " + new DisplayName(it.name(), it.nameDetail()).full()).toList();
  }

  RoomRow requireRoom(UUID id) {
    return roomRepository.find(id).orElseThrow(this::notFound);
  }

  // 구경만 한 사람과 없는 결과를 구분해 알리지 않는다
  private RoomRow requireResult(UUID id, int round, UUID memberId) {
    return roomRepository.findFinished(id, round)
        .filter(it -> isHost(it, memberId) || roomRepository.findPlayers(id, round).stream().anyMatch(player -> player.memberId().equals(memberId)))
        .orElseThrow(this::notFound);
  }

  private StoredFile getImage(RoomRow room, int number) {
    UUID imageId = number < 1 ? null : roomRepository.findQuestion(room.id(), number).imageId();
    if (imageId == null) {
      throw notFound();
    }
    return fileService.getQuizImage(imageId);
  }

  private Question toQuestion(RoomRow room, UUID memberId, String imagePath) {
    QuizQuestion question = roomRepository.findQuestion(room.id(), room.number());
    if (room.phase() == QuizPhase.READY) {
      return new Question(room.number(), question.kind(), question.seconds(), room.startsAt(), room.endsAt(), null, null, null, null);
    }
    MyAnswer mine = findMyAnswers(room, memberId).get(room.number());
    return new Question(room.number(), question.kind(), question.seconds(), room.startsAt(), room.endsAt(), question.text(), question.choices(),
        imageUrl(room, question, room.number(), imagePath), mine == null ? null : mine.answer());
  }

  /** from번부터 끝난 문제까지. counted면 답마다 고른 사람 수도 준다 */
  private List<QuizRevealResponse> toReveals(RoomRow room, UUID memberId, String imagePath, int from, boolean counted) {
    List<QuizQuestion> questions = roomRepository.findQuestions(room.id());
    Map<Integer, List<AnswerCount>> answers = !counted ? Map.of()
        : roomRepository.countAnswers(room.id(), room.round()).stream().collect(Collectors.groupingBy(AnswerCount::number));
    Map<Integer, MyAnswer> mine = findMyAnswers(room, memberId);
    return IntStream.rangeClosed(from, room.completedCount()).mapToObj(number -> {
      QuizQuestion question = questions.get(number - 1);
      MyAnswer my = mine.get(number);
      return new QuizRevealResponse(number, question.kind(), question.text(), question.choices(), imageUrl(room, question, number, imagePath),
          question.seconds(), question.answers(), question.explanation(),
          counted ? toCounts(room, question, answers.getOrDefault(number, List.of())) : null,
          my == null ? null : my.answer(), my == null ? null : my.correct(), my == null ? null : my.elapsedMillis());
    }).toList();
  }

  private Counts toCounts(RoomRow room, QuizQuestion question, List<AnswerCount> answers) {
    int answered = answers.stream().mapToInt(AnswerCount::count).sum();
    int correct = answers.stream().filter(AnswerCount::correct).mapToInt(AnswerCount::count).sum();
    Map<String, Integer> choices = question.kind() == QuizKind.SHORT ? null : question.options().stream().collect(Collectors.toMap(Function.identity(),
        option -> answers.stream().filter(it -> it.answer().equals(option)).mapToInt(AnswerCount::count).sum(), (left, right) -> left, LinkedHashMap::new));
    return new Counts(room.playerCount(), correct, answered - correct, room.playerCount() - answered, choices);
  }

  private Map<Integer, MyAnswer> findMyAnswers(RoomRow room, UUID memberId) {
    return memberId == null ? Map.of()
        : roomRepository.findMyAnswers(room.id(), room.round(), memberId).stream().collect(Collectors.toMap(MyAnswer::number, Function.identity()));
  }

  // 탈퇴한 방장이 올린 사진은 지워졌다
  private String imageUrl(RoomRow room, QuizQuestion question, int number, String imagePath) {
    return question.imageId() == null || room.hostId() == null ? null : imagePath + "/questions/" + number + "/image";
  }

  private List<Player> toPlayers(RoomRow room, List<PlayerRow> players, UUID memberId) {
    Map<UUID, DisplayName> names = QuizNames.decide(players, room.nicknameAllowed(), memberId == null);
    return players.stream().map(it -> new Player(it.id(), names.get(it.id()).name(), names.get(it.id()).detail(), it.memberId().equals(room.hostId()),
        it.memberId().equals(memberId))).toList();
  }

  private List<QuizRankResponse> toRanking(RoomRow room, UUID memberId, boolean masked) {
    List<RankRow> ranking = roomRepository.findRanking(room.id(), room.round());
    Map<UUID, DisplayName> names = QuizNames.decide(
        ranking.stream().map(it -> new PlayerRow(it.id(), it.memberId(), it.name(), it.major(), it.admission())).toList(), room.nicknameAllowed(), masked);
    return ranking.stream().map(it -> new QuizRankResponse(it.rank(), room.completedCount() > 1 ? it.previousRank() - it.rank() : 0, it.id(),
        names.get(it.id()).name(), names.get(it.id()).detail(), it.memberId().equals(memberId), it.correctCount(), it.timeMillis())).toList();
  }

  private boolean isHost(RoomRow room, UUID memberId) {
    return memberId != null && memberId.equals(room.hostId());
  }

  private Instant hostDeadline(RoomRow room) {
    boolean waiting = room.phase() == QuizPhase.LOBBY || room.phase().isPlaying();
    return waiting && !room.hostConnected() ? room.hostDeadline() : null;
  }

  // 시각만 흘러 단계가 바뀌어도 화면이 다시 받게 단계를 섞는다
  private long version(RoomRow room) {
    return room.version() * QuizPhase.values().length + room.phase().ordinal();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
