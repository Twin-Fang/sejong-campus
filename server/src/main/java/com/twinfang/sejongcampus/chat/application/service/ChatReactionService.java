package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatReactionChangeResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReactorResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatReactionChanged;
import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository.Receiver;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReactionRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReactionRepository.Summary;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Participant;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 메시지의 공감. 메시지를 남기지 않으므로 안 읽은 수, 방의 차례, 푸시는 바뀌지 않는다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ChatReactionService {

  private final ChatRoomService roomService;
  private final ChatRoomRepository roomRepository;
  private final ChatMessageRepository messageRepository;
  private final ChatReactionRepository reactionRepository;
  private final CommunityRestrictionService restrictionService;
  private final ApplicationEventPublisher eventPublisher;

  /** 이미 다른 공감을 했으면 바꾼다. 메시지를 보낼 수 있는 방에서, 답장할 수 있는 메시지에만 한다 */
  public void react(UUID roomId, UUID memberId, UUID messageId, ChatReactionType type) {
    restrictionService.requireWritable(memberId);
    roomRepository.lock(roomId);
    Participant participant = roomService.requireParticipant(roomId, memberId);
    if (participant.closed()) {
      throw new CustomException(ErrorCode.CHAT_ROOM_CLOSED);
    }
    if (participant.kind().isDirect()) {
      // 메시지와 달리 나간 상대를 다시 부르지 않는다
      roomService.requireSendable(participant, memberId, roomRepository.findPeer(participant.id()).filter(peer -> !peer.left()));
    }
    requireReactable(roomId, memberId, messageId);
    if (reactionRepository.save(messageId, participant.id(), type)) {
      publish(roomId, messageId);
    }
  }

  /** 내가 한 것을 거두는 일이라, 닫힌 방이나 차단한 사이에서도 방에 있으면 할 수 있다 */
  public void cancel(UUID roomId, UUID memberId, UUID messageId) {
    roomRepository.lock(roomId);
    if (reactionRepository.delete(messageId, roomService.requireParticipant(roomId, memberId).id())) {
      publish(roomId, messageId);
    }
  }

  @Transactional(readOnly = true)
  public List<ChatReactorResponse> getReactors(UUID roomId, UUID memberId, UUID messageId) {
    roomService.requireParticipant(roomId, memberId);
    requireReactable(roomId, memberId, messageId);
    return reactionRepository.findReactors(messageId, memberId);
  }

  /** 지금의 공감을 이 메시지를 볼 수 있는 사람마다 준다 */
  @Transactional(readOnly = true)
  public Map<UUID, ChatReactionChangeResponse> getReceived(ChatReactionChanged changed) {
    List<UUID> memberIds = messageRepository.findReceivers(changed.messageId()).stream().map(Receiver::memberId).toList();
    Map<UUID, Summary> summaries = reactionRepository.findByViewers(changed.messageId(), memberIds);
    return memberIds.stream().collect(Collectors.toMap(Function.identity(), memberId -> {
      Summary summary = summaries.getOrDefault(memberId, Summary.EMPTY);
      return new ChatReactionChangeResponse(changed.roomId(), changed.messageId(), changed.version(), summary.counts(), summary.mine());
    }));
  }

  private void requireReactable(UUID roomId, UUID memberId, UUID messageId) {
    if (messageRepository.findRepliable(memberId, List.of(messageId)).stream().noneMatch(found -> found.roomId().equals(roomId))) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  // 방을 잠근 채로 번호를 받아, 번호가 큰 쪽이 늘 나중의 상태를 읽는다
  private void publish(UUID roomId, UUID messageId) {
    eventPublisher.publishEvent(new ChatReactionChanged(roomId, messageId, reactionRepository.nextVersion()));
  }
}
