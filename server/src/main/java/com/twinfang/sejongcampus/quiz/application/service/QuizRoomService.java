package com.twinfang.sejongcampus.quiz.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.game.core.RoomCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizAnswerRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizReportRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRoomRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRoomSettings;
import com.twinfang.sejongcampus.quiz.core.QuizFinishReason;
import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRepository.QuizRow;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.PlayerRow;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.RoomRow;
import java.time.Duration;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 함께 푸는 방을 바꾼다. 바꾸는 일은 모두 방을 잠근 뒤에 해서 서버가 둘이어도 한 번에 하나씩 이루어진다 */
@Service
@RequiredArgsConstructor
@Transactional
public class QuizRoomService {

  private static final int CAPACITY = 100;
  private static final int MAX_NICKNAME_LENGTH = 10;
  private static final int LEAD_SECONDS = 3;

  private final QuizService quizService;
  private final QuizRepository quizRepository;
  private final QuizRoomRepository roomRepository;
  private final MemberService memberService;
  private final CommunityRestrictionService restrictionService;

  public UUID create(UUID memberId, QuizRoomRequest request) {
    restrictionService.requireWritable(memberId);
    QuizRow quiz = quizService.requireMine(memberId, request.quizId());
    if (quiz.hiddenReason() != null) {
      throw new CustomException(ErrorCode.QUIZ_HIDDEN);
    }
    if (!quiz.completed()) {
      throw new CustomException(ErrorCode.QUIZ_NOT_COMPLETED);
    }
    UUID id = Stream.generate(RoomCode::create).map(code -> roomRepository.create(code, quiz, request.settings())).flatMap(Optional::stream)
        .findFirst().orElseThrow();
    quizRepository.markOpened(quiz.id());
    if (request.settings().hostPlays()) {
      enter(requireRoom(id), memberId, request.settings().nickname());
    }
    return id;
  }

  @Transactional(readOnly = true)
  public UUID findByCode(String code) {
    return roomRepository.findOpenByCode(code.strip().toUpperCase()).orElseThrow(() -> new CustomException(ErrorCode.QUIZ_CODE_NOT_FOUND));
  }

  /** 이미 들어와 있으면 그대로 두고, 나갔던 사람은 시작한 뒤에도 쓰던 이름으로 돌아온다 */
  public void join(UUID id, UUID memberId, String nickname) {
    restrictionService.requireWritable(memberId);
    RoomRow room = lockOpen(id);
    if (memberId.equals(room.hostId())) {
      throw new CustomException(ErrorCode.QUIZ_HOST_JOIN);
    }
    if (findPlayer(room, memberId).isPresent()) {
      roomRepository.comeBack(id, memberId);
      return;
    }
    if (room.phase() != QuizPhase.LOBBY) {
      throw new CustomException(ErrorCode.QUIZ_STARTED);
    }
    enter(room, memberId, nickname);
    roomRepository.touch(id);
  }

  /** 방장이 나가면 방은 그대로 두고 3분 동안 기다린다 */
  public void leave(UUID id, UUID memberId) {
    roomRepository.lock(id);
    RoomRow room = requireRoom(id);
    boolean lobby = room.phase() == QuizPhase.LOBBY;
    if (!lobby && !room.phase().isPlaying()) {
      return;
    }
    boolean host = memberId.equals(room.hostId());
    if (host) {
      roomRepository.leaveHost(id);
    }
    findPlayer(room, memberId).ifPresent(player -> {
      if (!lobby) {
        roomRepository.leave(player.id());
        closeIfAllAnswered(room);
      } else if (!host) {
        roomRepository.removePlayer(player.id());
        roomRepository.touch(id);
      }
    });
  }

  /** 대기실에서만 바꾼다. 다른 사람이 들어온 뒤에는 방 이름만 바꿀 수 있다 */
  public void changeSettings(UUID id, UUID memberId, QuizRoomSettings settings) {
    restrictionService.requireWritable(memberId);
    RoomRow room = lockForHost(id, memberId);
    if (room.phase() != QuizPhase.LOBBY) {
      throw new CustomException(ErrorCode.QUIZ_STARTED, "시작하기 전에 바꿀 수 있어요.");
    }
    boolean ruleChanged = room.nicknameAllowed() != settings.nicknameAllowed() || room.hostPlays() != settings.hostPlays();
    if (ruleChanged && roomRepository.findPlayers(id, room.round()).stream().anyMatch(it -> !it.memberId().equals(memberId))) {
      throw new CustomException(ErrorCode.QUIZ_SETTINGS_FIXED);
    }
    roomRepository.changeSettings(id, settings);
    findPlayer(room, memberId).ifPresent(it -> roomRepository.removePlayer(it.id()));
    if (settings.hostPlays()) {
      enter(requireRoom(id), memberId, settings.nickname());
    }
  }

  /** 대기실이면 시작하고, 정답을 보고 있으면 다음 문제로, 마지막 문제였으면 마지막 순위로 넘어간다 */
  public void next(UUID id, UUID memberId, int seenNumber) {
    RoomRow room = lockForHost(id, memberId);
    if (room.number() != seenNumber || room.phase() == QuizPhase.FINISHED) {
      return;
    }
    if (room.phase() == QuizPhase.LOBBY && room.playerCount() <= (room.hostPlays() ? 1 : 0)) {
      throw new CustomException(ErrorCode.QUIZ_NO_PLAYER);
    }
    if (room.phase() != QuizPhase.LOBBY && room.phase() != QuizPhase.REVEAL) {
      throw new CustomException(ErrorCode.QUIZ_NOT_REVEALED);
    }
    if (room.number() == room.questionCount()) {
      roomRepository.finish(id, room.round(), QuizFinishReason.COMPLETED);
      return;
    }
    int number = room.number() + 1;
    roomRepository.openQuestion(id, room.round(), number, LEAD_SECONDS, roomRepository.findQuestion(id, number).seconds());
  }

  /** 지금 문제를 바로 마감한다 */
  public void stop(UUID id, UUID memberId, int seenNumber) {
    RoomRow room = lockForHost(id, memberId);
    if (room.phase() == QuizPhase.QUESTION && room.number() == seenNumber) {
      roomRepository.closeQuestion(id, room.round());
    }
  }

  /** 대기실이면 방을 닫고, 푸는 중이면 끝난 문제까지의 순위로 마친다 */
  public void end(UUID id, UUID memberId) {
    RoomRow room = lockForHost(id, memberId);
    if (room.phase() == QuizPhase.LOBBY) {
      roomRepository.close(id, room.round());
    } else if (room.phase().isPlaying()) {
      roomRepository.finish(id, room.round(), QuizFinishReason.HOST_ENDED);
    }
  }

  public void playAgain(UUID id, UUID memberId) {
    restrictionService.requireWritable(memberId);
    RoomRow room = lockForHost(id, memberId);
    if (room.phase() == QuizPhase.LOBBY) {
      return;
    }
    if (room.phase() != QuizPhase.FINISHED) {
      throw new CustomException(ErrorCode.QUIZ_NOT_FINISHED);
    }
    roomRepository.startNextRound(room);
  }

  /** 맞았는지는 알리지 않는다. 모두 냈으면 바로 마감한다 */
  public void answer(UUID id, UUID memberId, QuizAnswerRequest request) {
    RoomRow room = lockOpen(id);
    PlayerRow player = findPlayer(room, memberId).orElseThrow(() -> new CustomException(ErrorCode.QUIZ_NOT_JOINED));
    if (request.number() > room.number() || room.phase() == QuizPhase.READY) {
      throw new CustomException(ErrorCode.QUIZ_NOT_OPEN);
    }
    if (request.number() < room.number() || room.phase() != QuizPhase.QUESTION) {
      throw new CustomException(ErrorCode.QUIZ_TIME_OVER);
    }
    QuizQuestion question = roomRepository.findQuestion(id, room.number());
    if (!question.isAnswerable(request.answer())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "이 문제에 맞는 답을 골라 주세요.");
    }
    if (!roomRepository.answer(player.id(), room.number(), request.answer(), question.isCorrect(request.answer()),
        Duration.between(room.startsAt(), room.now()).toMillis())) {
      throw new CustomException(ErrorCode.QUIZ_ANSWERED);
    }
    closeIfAllAnswered(room);
  }

  public void report(UUID id, UUID memberId, QuizReportRequest request) {
    RoomRow room = requireRoom(id);
    // 퀴즈를 지웠으면 문제는 방에만 남아 있다
    roomRepository.report(id, request.aboutQuiz() ? room.quizId() : null, memberId, request.reason().name(),
        request.detail() == null ? "" : request.detail().strip());
  }

  private void enter(RoomRow room, UUID memberId, String nickname) {
    if (room.playerCount() >= CAPACITY) {
      throw new CustomException(ErrorCode.QUIZ_ROOM_FULL);
    }
    roomRepository.join(room.id(), room.round(), memberId, decideName(room, memberId, nickname == null ? "" : nickname.strip()));
  }

  private String decideName(RoomRow room, UUID memberId, String nickname) {
    String realName = memberService.getMember(memberId).getName();
    if (!room.nicknameAllowed()) {
      if (!nickname.isEmpty()) {
        throw new CustomException(ErrorCode.QUIZ_REAL_NAME_ONLY);
      }
      return realName;
    }
    if (nickname.isEmpty()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "방에서 쓸 이름을 적어 주세요.");
    }
    if (nickname.length() > MAX_NICKNAME_LENGTH && !nickname.equals(realName)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "이름은 10자까지 적을 수 있어요.");
    }
    if (roomRepository.findPlayers(room.id(), room.round()).stream().anyMatch(it -> it.name().equals(nickname))) {
      throw new CustomException(ErrorCode.QUIZ_NAME_TAKEN);
    }
    return nickname;
  }

  private void closeIfAllAnswered(RoomRow room) {
    if (room.phase() == QuizPhase.QUESTION && roomRepository.isAllAnswered(room.id(), room.round(), room.number())) {
      roomRepository.closeQuestion(room.id(), room.round());
    }
  }

  private Optional<PlayerRow> findPlayer(RoomRow room, UUID memberId) {
    return roomRepository.findPlayers(room.id(), room.round()).stream().filter(it -> it.memberId().equals(memberId)).findFirst();
  }

  private RoomRow lockForHost(UUID id, UUID memberId) {
    RoomRow room = lockOpen(id);
    if (!memberId.equals(room.hostId())) {
      throw new CustomException(ErrorCode.QUIZ_HOST_ONLY);
    }
    return room;
  }

  private RoomRow lockOpen(UUID id) {
    roomRepository.lock(id);
    RoomRow room = requireRoom(id);
    if (room.phase() == QuizPhase.CLOSED) {
      throw new CustomException(ErrorCode.QUIZ_ROOM_CLOSED);
    }
    return room;
  }

  private RoomRow requireRoom(UUID id) {
    return roomRepository.find(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
