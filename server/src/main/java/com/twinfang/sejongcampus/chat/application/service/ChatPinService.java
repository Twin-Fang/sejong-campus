package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatMessageSaved;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Participant;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 방마다 하나인 공지. 방에 있는 누구나 고정하고 내린다. 바뀌면 안내 메시지를 남겨 모두에게 실시간으로 알린다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ChatPinService {

  private final ChatRoomService roomService;
  private final ChatRoomRepository roomRepository;
  private final ChatMessageRepository messageRepository;
  private final CommunityRestrictionService restrictionService;
  private final ApplicationEventPublisher eventPublisher;

  public void pin(UUID roomId, UUID memberId, UUID messageId) {
    UUID participantId = lock(roomId, memberId);
    ChatMessageResponse message = messageRepository.findVisible(roomId, memberId, messageId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (message.type() != ChatMessageType.MESSAGE) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (roomRepository.pin(roomId, messageId, participantId)) {
      notice(roomId, participantId, "공지를 고정했어요");
    }
  }

  public void unpin(UUID roomId, UUID memberId) {
    UUID participantId = lock(roomId, memberId);
    if (roomRepository.unpin(roomId)) {
      notice(roomId, participantId, "고정한 공지를 내렸어요");
    }
  }

  /** 관리자가 숨긴 메시지를 공지에서 내린다. 다시 보이게 해도 고정은 돌아오지 않는다 */
  void unpinHidden(UUID messageId) {
    UUID roomId = messageRepository.find(messageId).roomId();
    roomRepository.lock(roomId);
    if (roomRepository.isPinned(roomId, messageId) && roomRepository.unpin(roomId)) {
      notice(roomId, null, "고정한 공지를 내렸어요");
    }
  }

  private UUID lock(UUID roomId, UUID memberId) {
    restrictionService.requireWritable(memberId);
    roomRepository.lock(roomId);
    Participant participant = roomService.requireParticipant(roomId, memberId);
    if (participant.closed()) {
      throw new CustomException(ErrorCode.CHAT_ROOM_CLOSED);
    }
    return participant.id();
  }

  private void notice(UUID roomId, UUID participantId, String content) {
    eventPublisher.publishEvent(new ChatMessageSaved(messageRepository.append(roomId, participantId, ChatMessageType.NOTICE, content, null)));
  }
}
