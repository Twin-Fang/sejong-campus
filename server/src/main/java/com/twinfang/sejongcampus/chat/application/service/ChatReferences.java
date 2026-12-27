package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReplyResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatStoryResponse;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository.Receiver;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReactionRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatReactionRepository.Summary;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 메시지가 가리키는 다른 메시지, 스토리, 피드의 글과 메시지의 공감. 보는 사람이 볼 수 있는 것만 채우고 나머지는 비운다 */
@Component
@RequiredArgsConstructor
class ChatReferences {

  private final ChatMessageRepository messageRepository;
  private final ChatReactionRepository reactionRepository;
  private final ChatFiles chatFiles;
  private final ChatStorySource storySource;
  private final ChatShareSource shareSource;

  List<ChatMessageResponse> fill(List<ChatMessageResponse> messages, UUID viewerId) {
    List<UUID> replyIds = ids(messages, message -> message.reply() == null ? null : message.reply().id());
    List<UUID> storyIds = ids(messages, message -> message.story() == null ? null : message.story().id());
    Map<UUID, ChatReplyResponse> replies = replyIds.isEmpty() ? Map.of()
        : chatFiles.fill(messageRepository.findRepliable(viewerId, replyIds)).stream()
            .collect(Collectors.toMap(ChatMessageResponse::id, ChatReplyResponse::of));
    Map<UUID, ChatStoryResponse> stories = storyIds.isEmpty() ? Map.of() : storySource.findVisible(storyIds, viewerId);
    Map<UUID, ChatShareResponse> shares = findShares(messages, viewerId);
    Map<UUID, Summary> reactions = reactionRepository.findByMessages(viewerId, messages.stream().map(ChatMessageResponse::id).toList());
    return messages.stream().map(message -> withReactions(message.withReferences(
        message.reply() == null ? null : replies.getOrDefault(message.reply().id(), ChatReplyResponse.UNAVAILABLE),
        message.story() == null ? null : message.story().id() == null ? ChatStoryResponse.UNAVAILABLE
            : stories.getOrDefault(message.story().id(), ChatStoryResponse.UNAVAILABLE),
        message.shared() == null ? null : shares.getOrDefault(message.shared().id(), ChatShareResponse.ofId(message.shared().type(), null))),
        reactions.get(message.id()))).toList();
  }

  /** 같은 메시지를 받을 사람마다 채운다. 방에 사람이 많아도 사람마다 따로 묻지 않는다 */
  Map<UUID, ChatMessageResponse> fillFor(Collection<UUID> receiverIds, ChatMessageResponse message) {
    Map<UUID, Summary> reactions = reactionRepository.findByViewers(message.id(), receiverIds);
    return fillReferencesFor(receiverIds, message).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> withReactions(entry.getValue(), reactions.get(entry.getKey()))));
  }

  private ChatMessageResponse withReactions(ChatMessageResponse message, Summary reactions) {
    Summary summary = reactions == null ? Summary.EMPTY : reactions;
    return message.withReactions(summary.counts(), summary.mine());
  }

  private Map<UUID, ChatMessageResponse> fillReferencesFor(Collection<UUID> receiverIds, ChatMessageResponse message) {
    if (message.shared() != null) {
      return fillShareFor(receiverIds, message);
    }
    if (message.reply() == null) {
      // 스토리에 한 답장은 1:1 방에만 있다
      return receiverIds.stream().collect(Collectors.toMap(Function.identity(),
          receiverId -> message.story() == null ? message : fill(List.of(message), receiverId).getFirst()));
    }
    ChatMessageResponse replied = chatFiles.fill(List.of(messageRepository.find(message.reply().id()))).getFirst();
    Set<UUID> allowed = replied.type() != ChatMessageType.MESSAGE ? Set.of()
        : messageRepository.findReceivers(replied.id()).stream().map(Receiver::memberId).collect(Collectors.toSet());
    ChatMessageResponse shown = message.withReferences(ChatReplyResponse.of(replied), null, null);
    ChatMessageResponse covered = message.withReferences(ChatReplyResponse.UNAVAILABLE, null, null);
    return receiverIds.stream().collect(Collectors.toMap(Function.identity(), receiverId -> allowed.contains(receiverId) ? shown : covered));
  }

  // 카드의 내용은 볼 수 있는 사람이면 누구에게나 같다
  private Map<UUID, ChatMessageResponse> fillShareFor(Collection<UUID> receiverIds, ChatMessageResponse message) {
    ChatShareResponse shared = message.shared();
    Set<UUID> allowed = receiverIds.isEmpty() ? Set.of() : shareSource.findViewers(shared.type(), shared.id(), receiverIds);
    ChatMessageResponse covered = message.withReferences(null, null, ChatShareResponse.ofId(shared.type(), null));
    ChatMessageResponse shown = allowed.isEmpty() ? covered : fill(List.of(message), allowed.iterator().next()).getFirst();
    return receiverIds.stream().collect(Collectors.toMap(Function.identity(), receiverId -> allowed.contains(receiverId) ? shown : covered));
  }

  private Map<UUID, ChatShareResponse> findShares(List<ChatMessageResponse> messages, UUID viewerId) {
    return messages.stream().map(ChatMessageResponse::shared).filter(Objects::nonNull)
        .collect(Collectors.groupingBy(ChatShareResponse::type, Collectors.mapping(ChatShareResponse::id, Collectors.toSet())))
        .entrySet().stream()
        .flatMap(entry -> shareSource.findVisible(entry.getKey(), entry.getValue(), viewerId).entrySet().stream())
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  /** 관리자에게 보일 카드. null은 보낸 글이 없는 메시지다. 사라진 것은 빠진다 */
  Map<UUID, AdminChatShareResponse> findSharesForAdmin(Stream<AdminChatShareResponse> shares) {
    return shares.filter(Objects::nonNull)
        .collect(Collectors.groupingBy(AdminChatShareResponse::type, Collectors.mapping(AdminChatShareResponse::id, Collectors.toSet())))
        .entrySet().stream()
        .flatMap(entry -> shareSource.findForAdmin(entry.getKey(), entry.getValue()).entrySet().stream())
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  private List<UUID> ids(List<ChatMessageResponse> messages, Function<ChatMessageResponse, UUID> toId) {
    return messages.stream().map(toId).filter(Objects::nonNull).distinct().toList();
  }
}
