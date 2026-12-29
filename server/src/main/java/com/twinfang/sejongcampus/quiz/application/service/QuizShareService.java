package com.twinfang.sejongcampus.quiz.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatQuizResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizShareRequest;
import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.RoomRow;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 방이나 마지막 순위를 채팅방에 남긴다. 순위는 서버에 적힌 것만 남길 수 있다 */
@Service
@RequiredArgsConstructor
@Transactional
public class QuizShareService {

  private static final int TOP = 3;

  private final QuizViewService viewService;
  private final QuizRoomRepository roomRepository;
  private final ChatMessageService messageService;

  @Value("${app.web.allowed-origins}")
  private List<String> webOrigins;

  public void share(UUID id, UUID memberId, QuizShareRequest request) {
    RoomRow room = viewService.requireRoom(id);
    if (room.phase() == QuizPhase.CLOSED) {
      throw new CustomException(ErrorCode.QUIZ_ROOM_CLOSED);
    }
    if (!memberId.equals(room.hostId()) && roomRepository.findPlayers(id, room.round()).stream().noneMatch(it -> it.memberId().equals(memberId))) {
      throw new CustomException(ErrorCode.QUIZ_NOT_JOINED);
    }
    // 카드를 모르는 앱에서도 들어올 수 있게 주소를 함께 적는다
    String url = "\n" + webOrigins.getFirst() + "/quizzes/rooms/" + id;
    if (!request.result()) {
      messageService.sendQuiz(request.chatRoomId(), memberId, request.clientMessageId(), "퀴즈 방을 열었어요: " + room.name() + url,
          new ChatQuizResponse(id, room.name(), room.questionCount(), room.nicknameAllowed(), null, null, null));
      return;
    }
    if (room.phase() != QuizPhase.FINISHED) {
      throw new CustomException(ErrorCode.QUIZ_NOT_FINISHED);
    }
    List<String> top = viewService.findTop(room, TOP);
    messageService.sendQuiz(request.chatRoomId(), memberId, request.clientMessageId(), "퀴즈 결과: " + room.name() + "\n" + String.join(" · ", top) + url,
        new ChatQuizResponse(id, room.name(), room.questionCount(), room.nicknameAllowed(), room.round(), top.stream().findFirst().orElse(""),
            String.join(" · ", top.stream().skip(1).toList())));
  }
}
