package com.twinfang.sejongcampus.game.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatGameResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.game.application.dto.request.GameShareRequest;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository.RoomRow;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository.SpinRow;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 방이나 결과를 채팅방에 남긴다. 결과는 서버에 적힌 것만 남길 수 있다 */
@Service
@RequiredArgsConstructor
@Transactional
public class GameShareService {

  private final GameRoomService roomService;
  private final GameRoomRepository roomRepository;
  private final ChatMessageService messageService;

  @Value("${app.web.allowed-origins}")
  private List<String> webOrigins;

  public void share(UUID id, UUID memberId, GameShareRequest request) {
    RoomRow room = roomService.requireOpen(id);
    roomService.requireJoined(id, memberId);
    if (request.number() == null) {
      // 카드를 모르는 앱에서도 들어올 수 있게 주소를 함께 적는다
      messageService.sendGame(request.chatRoomId(), memberId, request.clientMessageId(),
          "미니게임 방을 열었어요: " + room.name() + "\n" + webOrigins.getFirst() + "/games/rooms/" + id,
          new ChatGameResponse(id, room.game().name(), room.name(), null, null, null));
      return;
    }
    SpinRow spin = roomRepository.findStartedSpin(id, request.number()).filter(it -> !it.endsAt().isAfter(room.now()))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    String detail = spin.detail().isEmpty() ? "" : " · " + spin.detail();
    messageService.sendGame(request.chatRoomId(), memberId, request.clientMessageId(),
        spin.game().getLabel() + " " + spin.number() + "번째 결과: " + spin.title() + detail,
        new ChatGameResponse(id, spin.game().name(), room.name(), spin.number(), spin.title(), spin.detail()));
  }
}
