package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.request.ChatMessageRequest;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessagesResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatMessageSaved;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Participant;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Peer;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class ChatMessageService {

  private final ChatRoomService roomService;
  private final ChatRoomRepository roomRepository;
  private final ChatMessageRepository messageRepository;
  private final CommunityRestrictionService restrictionService;
  private final FileService fileService;
  private final ApplicationEventPublisher eventPublisher;

  /** 같은 clientMessageId로 다시 보내면 처음 저장한 메시지를 돌려준다 */
  public ChatMessageResponse send(UUID roomId, UUID memberId, ChatMessageRequest request) {
    if (request.content().isBlank() && request.fileIds().isEmpty()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "메시지를 적거나 사진을 골라 주세요.");
    }
    restrictionService.requireWritable(memberId);
    // 잠근 뒤에 확인해야 나가기, 같은 메시지 다시 보내기와 겹치지 않는다
    roomRepository.lock(roomId);
    Participant sender = roomService.requireParticipant(roomId, memberId);
    UUID id = messageRepository.findSent(sender.id(), request.clientMessageId())
        .orElseGet(() -> save(roomId, memberId, sender, request));
    return getSaved(id);
  }

  /** afterSeq가 있으면 그 다음부터, 없으면 beforeSeq 앞의(없으면 가장 최근의) 메시지를 준다 */
  @Transactional(readOnly = true)
  public ChatMessagesResponse getMessages(UUID roomId, UUID memberId, Long beforeSeq, Long afterSeq, int size) {
    roomService.requireParticipant(roomId, memberId);
    List<ChatMessageResponse> found = afterSeq == null
        ? messageRepository.findBefore(roomId, memberId, beforeSeq == null ? Long.MAX_VALUE : beforeSeq, size + 1)
        : messageRepository.findAfter(roomId, memberId, afterSeq, size + 1);
    List<ChatMessageResponse> messages = found.stream().limit(size).toList();
    return new ChatMessagesResponse(withFiles(afterSeq == null ? messages.reversed() : messages), found.size() > size);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID roomId, UUID memberId, UUID messageId, UUID fileId) {
    return fileService.getAttached(FilePurpose.CHAT_IMAGE, requireVisible(roomId, memberId, messageId).id(), fileId);
  }

  public void report(UUID roomId, UUID memberId, UUID messageId, ReportRequest request) {
    ChatMessageResponse message = requireVisible(roomId, memberId, messageId);
    if (message.type() != ChatMessageType.MESSAGE) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (roomService.requireParticipant(roomId, memberId).id().equals(message.senderId())) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    messageRepository.report(messageId, memberId, request.reason(), request.detail() == null ? "" : request.detail().strip());
  }

  /** 저장한 메시지 하나. 누가 볼 수 있는지는 부르는 쪽이 정한다 */
  @Transactional(readOnly = true)
  public ChatMessageResponse getSaved(UUID id) {
    return withFiles(List.of(messageRepository.find(id))).getFirst();
  }

  private UUID save(UUID roomId, UUID memberId, Participant sender, ChatMessageRequest request) {
    if (sender.kind().isDirect()) {
      requireReachable(sender, memberId);
    }
    UUID id = messageRepository.append(roomId, sender.id(), ChatMessageType.MESSAGE, request.content().strip(), request.clientMessageId());
    if (!request.fileIds().isEmpty()) {
      fileService.replace(FilePurpose.CHAT_IMAGE, id, memberId, request.fileIds());
    }
    eventPublisher.publishEvent(new ChatMessageSaved(id));
    return id;
  }

  /** 나간 상대라도 글에서 다시 말을 걸었으면 이 메시지부터 볼 수 있게 들어온다. 친구 방에서는 친구일 때만 보낸다 */
  private void requireReachable(Participant sender, UUID memberId) {
    Peer peer = roomRepository.findPeer(sender.id())
        .filter(found -> !found.left() || (found.recalled() && roomService.isOpen(sender.kind(), sender.targetId(), memberId)))
        .orElseThrow(() -> new CustomException(ErrorCode.CHAT_PEER_LEFT));
    if (peer.blocked()) {
      throw new CustomException(ErrorCode.CHAT_BLOCKED);
    }
    if (sender.kind() == ChatRoomKind.FRIEND_DIRECT && !roomService.isOpen(sender.kind(), sender.targetId(), memberId)) {
      throw new CustomException(ErrorCode.FRIEND_ONLY);
    }
    if (peer.left()) {
      roomRepository.reenter(peer.id());
    }
  }

  private ChatMessageResponse requireVisible(UUID roomId, UUID memberId, UUID messageId) {
    return messageRepository.findVisible(roomId, memberId, messageId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private List<ChatMessageResponse> withFiles(List<ChatMessageResponse> messages) {
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.CHAT_IMAGE,
        messages.stream().filter(message -> message.type() == ChatMessageType.MESSAGE).map(ChatMessageResponse::id).toList());
    return messages.stream().map(message -> message.withFiles(files.getOrDefault(message.id(), List.of()))).toList();
  }
}
