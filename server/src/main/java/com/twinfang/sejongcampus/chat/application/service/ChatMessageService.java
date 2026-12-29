package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.request.ChatMessageRequest;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatGameResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessagesResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatQuizResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatMessageSaved;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository.Receiver;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Participant;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Peer;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.emoticon.application.service.EmoticonService;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.nio.charset.StandardCharsets;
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
  private final ChatFiles chatFiles;
  private final ChatReferences chatReferences;
  private final EmoticonService emoticonService;
  private final ApplicationEventPublisher eventPublisher;

  // 그림을 모르는 곳(관리자의 신고 목록, 이전 버전)에서도 무엇이 왔는지 보이게 내용에 적어 둔다
  private static final String EMOTICON_CONTENT = "이모티콘";

  /** 동아리 회장단이 세종캠퍼스와의 방에 메시지를 보냈다 */
  public record LeaderMessageSaved() {
  }

  /** 학생이 세종캠퍼스와의 1:1 방에 메시지를 보냈다 */
  public record SupportReplySaved() {
  }

  /** 같은 clientMessageId로 다시 보내면 처음 저장한 메시지를 돌려준다 */
  public ChatMessageResponse send(UUID roomId, UUID memberId, ChatMessageRequest request) {
    if (request.emoticonId() == null && request.content().isBlank() && request.fileIds().isEmpty() && request.documentIds().isEmpty()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "메시지를 적거나 사진, 파일을 골라 주세요.");
    }
    return send(roomId, memberId, request, null);
  }

  /** 친구의 스토리에 한 답장을 두 사람의 방에 남긴다. 스토리를 볼 수 있는지는 부르는 쪽이 확인한다 */
  public void replyToStory(UUID roomId, UUID memberId, UUID clientMessageId, String content, UUID storyId) {
    send(roomId, memberId, new ChatMessageRequest(clientMessageId, content, null, null, null, null), storyId);
  }

  /** 미니게임의 방이나 결과를 남긴다. 다시 보내면 처음 것만 남는다 */
  public void sendGame(UUID roomId, UUID memberId, UUID clientMessageId, String content, ChatGameResponse game) {
    ChatMessageResponse sent = send(roomId, memberId, new ChatMessageRequest(clientMessageId, content, null, null, null, null), null);
    messageRepository.linkGame(sent.id(), game);
  }

  /** 퀴즈 방이나 결과를 남긴다. 다시 보내면 처음 것만 남는다 */
  public void sendQuiz(UUID roomId, UUID memberId, UUID clientMessageId, String content, ChatQuizResponse quiz) {
    ChatMessageResponse sent = send(roomId, memberId, new ChatMessageRequest(clientMessageId, content, null, null, null, null), null);
    messageRepository.linkQuiz(sent.id(), quiz);
  }

  /** 피드의 글이나 스토리를 보내고, 적은 글은 그다음 메시지로 보낸다. 볼 수 있는지는 부르는 쪽이 확인한다. 다시 보내면 처음 것만 남는다 */
  public void share(UUID roomId, UUID memberId, UUID clientMessageId, String content, ChatShareType type, UUID targetId) {
    ChatMessageResponse sent = send(roomId, memberId, new ChatMessageRequest(clientMessageId, type.getContent(), null, null, null, null), null);
    messageRepository.linkShare(sent.id(), type, targetId);
    if (!content.isBlank()) {
      UUID contentMessageId = UUID.nameUUIDFromBytes(clientMessageId.toString().getBytes(StandardCharsets.UTF_8));
      send(roomId, memberId, new ChatMessageRequest(contentMessageId, content, null, null, null, null), null);
    }
  }

  /** 관리자가 세종캠퍼스 이름으로 보낸다. 같은 clientMessageId로 다시 보내면 false다 */
  public boolean sendOfficial(UUID roomId, String adminName, UUID clientMessageId, String content) {
    roomRepository.lock(roomId);
    if (messageRepository.existsOfficial(roomId, clientMessageId)) {
      return false;
    }
    if (roomRepository.isClosed(roomId)) {
      throw new CustomException(ErrorCode.CHAT_ROOM_CLOSED);
    }
    UUID id = messageRepository.append(roomId, null, ChatMessageType.MESSAGE, content.strip(), clientMessageId);
    messageRepository.markOfficial(id, adminName);
    eventPublisher.publishEvent(new ChatMessageSaved(id));
    return true;
  }

  private ChatMessageResponse send(UUID roomId, UUID memberId, ChatMessageRequest request, UUID storyId) {
    restrictionService.requireWritable(memberId);
    // 잠근 뒤에 확인해야 나가기, 같은 메시지 다시 보내기와 겹치지 않는다
    roomRepository.lock(roomId);
    Participant sender = roomService.requireParticipant(roomId, memberId);
    UUID id = messageRepository.findSent(sender.id(), request.clientMessageId())
        .orElseGet(() -> save(roomId, memberId, sender, request, storyId));
    return chatReferences.fill(List.of(getSaved(id)), memberId).getFirst();
  }

  /** afterSeq가 있으면 그 다음부터, 없으면 beforeSeq 앞의(없으면 가장 최근의) 메시지를 준다 */
  @Transactional(readOnly = true)
  public ChatMessagesResponse getMessages(UUID roomId, UUID memberId, Long beforeSeq, Long afterSeq, int size) {
    roomService.requireParticipant(roomId, memberId);
    List<ChatMessageResponse> found = afterSeq == null
        ? messageRepository.findBefore(roomId, memberId, beforeSeq == null ? Long.MAX_VALUE : beforeSeq, size + 1)
        : messageRepository.findAfter(roomId, memberId, afterSeq, size + 1);
    List<ChatMessageResponse> messages = found.stream().limit(size).toList();
    return new ChatMessagesResponse(chatReferences.fill(chatFiles.fill(afterSeq == null ? messages.reversed() : messages), memberId), found.size() > size);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID roomId, UUID memberId, UUID messageId, UUID fileId) {
    return chatFiles.get(requireVisible(roomId, memberId, messageId).id(), fileId);
  }

  public void report(UUID roomId, UUID memberId, UUID messageId, ReportRequest request) {
    ChatMessageResponse message = requireVisible(roomId, memberId, messageId);
    if (message.type() != ChatMessageType.MESSAGE || message.official()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (roomService.requireParticipant(roomId, memberId).id().equals(message.senderId())) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    messageRepository.report(messageId, memberId, request.reason(), request.detail() == null ? "" : request.detail().strip());
  }

  /** 저장한 메시지를 받을 사람마다 준다. 답장한 메시지와 스토리는 그 사람이 볼 수 있을 때만 담는다 */
  @Transactional(readOnly = true)
  public Map<UUID, ChatMessageResponse> getReceived(UUID id) {
    return chatReferences.fillFor(messageRepository.findReceivers(id).stream().map(Receiver::memberId).toList(), getSaved(id));
  }

  // reply, story, shared에는 아직 id만 있다
  private ChatMessageResponse getSaved(UUID id) {
    return chatFiles.fill(List.of(messageRepository.find(id))).getFirst();
  }

  private UUID save(UUID roomId, UUID memberId, Participant sender, ChatMessageRequest request, UUID storyId) {
    if (sender.closed()) {
      throw new CustomException(ErrorCode.CHAT_ROOM_CLOSED);
    }
    if (sender.kind().isDirect()) {
      requireReachable(sender, memberId);
    }
    UUID replyToId = request.replyToId();
    if (replyToId != null && messageRepository.findRepliable(memberId, List.of(replyToId)).stream().noneMatch(found -> found.roomId().equals(roomId))) {
      throw new CustomException(ErrorCode.CHAT_REPLY_UNAVAILABLE);
    }
    UUID emoticonId = request.emoticonId();
    if (emoticonId != null) {
      emoticonService.requireSendable(memberId, emoticonId);
    }
    UUID id = messageRepository.append(roomId, sender.id(), ChatMessageType.MESSAGE, emoticonId == null ? request.content().strip() : EMOTICON_CONTENT,
        request.clientMessageId());
    if (emoticonId != null) {
      messageRepository.linkEmoticon(id, emoticonId);
    }
    if (replyToId != null) {
      messageRepository.linkReply(id, replyToId);
    }
    if (storyId != null) {
      messageRepository.linkStory(id, storyId);
    }
    chatFiles.attach(id, memberId, request.fileIds(), request.documentIds());
    eventPublisher.publishEvent(new ChatMessageSaved(id));
    if (sender.kind() == ChatRoomKind.CLUB_LEADER_GROUP) {
      eventPublisher.publishEvent(new LeaderMessageSaved());
    } else if (sender.kind() == ChatRoomKind.SUPPORT_GROUP) {
      eventPublisher.publishEvent(new SupportReplySaved());
    }
    return id;
  }

  /** 나간 상대라도 글에서 다시 말을 걸었으면 이 메시지부터 볼 수 있게 들어온다. 친구 방에서는 친구일 때만 보낸다 */
  private void requireReachable(Participant sender, UUID memberId) {
    Peer peer = roomService.requireSendable(sender, memberId, roomRepository.findPeer(sender.id())
        .filter(found -> !found.left() || (found.recalled() && roomService.isOpen(sender.kind(), sender.targetId(), memberId))));
    if (peer.left()) {
      roomRepository.reenter(peer.id());
    }
  }

  private ChatMessageResponse requireVisible(UUID roomId, UUID memberId, UUID messageId) {
    return messageRepository.findVisible(roomId, memberId, messageId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
