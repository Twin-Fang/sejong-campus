package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReplyResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatStoryResponse;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository.Receiver;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 메시지가 가리키는 다른 메시지와 스토리. 보는 사람이 볼 수 있는 것만 채우고 나머지는 비운다 */
@Component
@RequiredArgsConstructor
class ChatReferences {

  private final ChatMessageRepository messageRepository;
  private final ChatFiles chatFiles;
  private final ChatStorySource storySource;

  List<ChatMessageResponse> fill(List<ChatMessageResponse> messages, UUID viewerId) {
    List<UUID> replyIds = ids(messages, message -> message.reply() == null ? null : message.reply().id());
    List<UUID> storyIds = ids(messages, message -> message.story() == null ? null : message.story().id());
    Map<UUID, ChatReplyResponse> replies = replyIds.isEmpty() ? Map.of()
        : chatFiles.fill(messageRepository.findRepliable(viewerId, replyIds)).stream()
            .collect(Collectors.toMap(ChatMessageResponse::id, ChatReplyResponse::of));
    Map<UUID, ChatStoryResponse> stories = storyIds.isEmpty() ? Map.of() : storySource.findVisible(storyIds, viewerId);
    return messages.stream().map(message -> message.withReferences(
        message.reply() == null ? null : replies.getOrDefault(message.reply().id(), ChatReplyResponse.UNAVAILABLE),
        message.story() == null ? null : message.story().id() == null ? ChatStoryResponse.UNAVAILABLE
            : stories.getOrDefault(message.story().id(), ChatStoryResponse.UNAVAILABLE))).toList();
  }

  /** 같은 메시지를 받을 사람마다 채운다. 방에 사람이 많아도 사람마다 따로 묻지 않는다 */
  Map<UUID, ChatMessageResponse> fillFor(Collection<UUID> receiverIds, ChatMessageResponse message) {
    if (message.reply() == null) {
      // 스토리에 한 답장은 1:1 방에만 있다
      return receiverIds.stream().collect(Collectors.toMap(Function.identity(),
          receiverId -> message.story() == null ? message : fill(List.of(message), receiverId).getFirst()));
    }
    ChatMessageResponse replied = chatFiles.fill(List.of(messageRepository.find(message.reply().id()))).getFirst();
    Set<UUID> allowed = replied.type() != ChatMessageType.MESSAGE ? Set.of()
        : messageRepository.findReceivers(replied.id()).stream().map(Receiver::memberId).collect(Collectors.toSet());
    ChatMessageResponse shown = message.withReferences(ChatReplyResponse.of(replied), null);
    ChatMessageResponse covered = message.withReferences(ChatReplyResponse.UNAVAILABLE, null);
    return receiverIds.stream().collect(Collectors.toMap(Function.identity(), receiverId -> allowed.contains(receiverId) ? shown : covered));
  }

  private List<UUID> ids(List<ChatMessageResponse> messages, Function<ChatMessageResponse, UUID> toId) {
    return messages.stream().map(toId).filter(Objects::nonNull).distinct().toList();
  }
}
