package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatMessagesResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatMessagesResponse.Message;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatReactionResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomDetailResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomDetailResponse.Participant;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminMemberChatResponse;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.chat.infrastructure.repository.AdminChatRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReactionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 관리자는 모든 방의 대화를 볼 수 있고, 방을 열어 본 것은 관리 기록에 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminChatService {

  private static final int MESSAGE_LIMIT = 50;

  private final AdminChatRepository chatRepository;
  private final ChatReactionRepository reactionRepository;
  private final AdminActionRepository adminActionRepository;
  private final ChatFiles chatFiles;
  private final ChatReferences chatReferences;
  private final ChatRoomService chatRoomService;

  @Transactional(readOnly = true)
  public Page<AdminChatRoomResponse> search(String query, ChatRoomKind kind, int page, int size) {
    return chatRepository.search(query.strip(), kind, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public List<AdminChatRoomResponse> getRoomsOf(UUID targetId) {
    return chatRepository.findByTarget(targetId);
  }

  public AdminChatRoomDetailResponse open(UUID roomId, String adminName) {
    AdminChatRoomResponse room = chatRepository.findRoom(roomId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    List<Participant> participants = chatRepository.findParticipants(roomId);
    adminActionRepository.insert(adminName, AdminActionType.CHAT_VIEW, studentIds(participants), "전체 대화 · " + room.title());
    return new AdminChatRoomDetailResponse(room, chatRoomService.findLabel(room.kind(), room.targetId()), chatRepository.findPost(room.targetId()).orElse(null), participants,
        chatRepository.hasWithdrawn(roomId), getMessages(roomId, Long.MAX_VALUE));
  }

  @Transactional(readOnly = true)
  public AdminChatMessagesResponse getMessages(UUID roomId, long beforeSeq) {
    List<Message> found = chatRepository.findMessages(roomId, beforeSeq, MESSAGE_LIMIT + 1);
    List<Message> messages = found.stream().limit(MESSAGE_LIMIT).toList().reversed();
    Map<UUID, List<FileResponse>> files = chatFiles.find(messages.stream().map(Message::id).toList());
    Map<UUID, SentEmoticonResponse> emoticons = chatFiles.findEmoticons(messages.stream().map(Message::emoticon), true);
    Map<UUID, AdminChatShareResponse> shares = chatReferences.findSharesForAdmin(messages.stream().map(Message::shared));
    Map<UUID, List<AdminChatReactionResponse>> reactions = reactionRepository.findForAdmin(messages.stream().map(Message::id).toList());
    return new AdminChatMessagesResponse(
        messages.stream().map(message -> message.with(files.getOrDefault(message.id(), List.of()),
            message.emoticon() == null ? null : emoticons.get(message.emoticon().id()),
            message.shared() == null ? null : shares.getOrDefault(message.shared().id(), message.shared()),
            reactions.getOrDefault(message.id(), List.of()))).toList(),
        found.size() > MESSAGE_LIMIT);
  }

  @Transactional(readOnly = true)
  public void requireRoomAccess(UUID roomId, CurrentAdmin admin) {
    requireAccess(chatRepository.findKind(roomId), admin);
  }

  @Transactional(readOnly = true)
  public void requireMessageAccess(UUID messageId, CurrentAdmin admin) {
    requireAccess(chatRepository.findKindOfMessage(messageId), admin);
  }

  // 세종캠퍼스가 함께 있는 방은 그 일을 맡은 관리자도 본다. 학생끼리의 방은 채팅 보기 권한이 있어야 한다
  private void requireAccess(Optional<ChatRoomKind> kind, CurrentAdmin admin) {
    AdminPermission needed = switch (kind.orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND))) {
      case SUPPORT_GROUP -> AdminPermission.SUPPORT;
      case CLUB_LEADER_GROUP -> AdminPermission.CLUB_LEADER;
      default -> AdminPermission.CHAT_VIEW;
    };
    if (!admin.has(needed) && !admin.has(AdminPermission.CHAT_VIEW)) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID messageId, UUID fileId) {
    return chatFiles.get(messageId, fileId);
  }

  @Transactional(readOnly = true)
  public Page<AdminMemberChatResponse> getMemberRooms(UUID memberId, int page, int size) {
    return chatRepository.findByMember(memberId, PageRequest.of(page, size));
  }

  // 단체 방은 많게는 300명이라 한 명만 적는다
  private String studentIds(List<Participant> participants) {
    List<String> ids = participants.stream().map(Participant::studentId).toList();
    return ids.size() > 2 ? "%s 외 %d명".formatted(ids.getFirst(), ids.size() - 1) : String.join(", ", ids);
  }
}
