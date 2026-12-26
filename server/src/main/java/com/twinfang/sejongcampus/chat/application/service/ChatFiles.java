package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.emoticon.application.service.EmoticonService;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 메시지에 붙은 사진, 문서와 이모티콘. 메시지를 볼 수 있는지는 부르는 쪽이 확인한다 */
@Component
@RequiredArgsConstructor
class ChatFiles {

  private final FileService fileService;
  private final EmoticonService emoticonService;

  void attach(UUID messageId, UUID memberId, List<UUID> imageIds, List<UUID> documentIds) {
    if (!imageIds.isEmpty()) {
      fileService.replace(FilePurpose.CHAT_IMAGE, messageId, memberId, imageIds);
    }
    if (!documentIds.isEmpty()) {
      fileService.replace(FilePurpose.CHAT_FILE, messageId, memberId, documentIds);
    }
  }

  /** 메시지마다 사진 다음에 문서를 준다 */
  Map<UUID, List<FileResponse>> find(Collection<UUID> messageIds) {
    return Stream.of(FilePurpose.CHAT_IMAGE, FilePurpose.CHAT_FILE)
        .flatMap(purpose -> fileService.findByTargets(purpose, messageIds).entrySet().stream())
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue,
            (images, documents) -> Stream.concat(images.stream(), documents.stream()).toList()));
  }

  StoredFile get(UUID messageId, UUID fileId) {
    FilePurpose purpose = find(List.of(messageId)).getOrDefault(messageId, List.of()).stream()
        .anyMatch(file -> file.id().equals(fileId) && !file.fileType().isImage()) ? FilePurpose.CHAT_FILE : FilePurpose.CHAT_IMAGE;
    return fileService.getAttached(purpose, messageId, fileId);
  }

  /** 숨긴 메시지와 안내에는 붙이지 않는다 */
  List<ChatMessageResponse> fill(Collection<ChatMessageResponse> messages) {
    Map<UUID, List<FileResponse>> files = find(messages.stream()
        .filter(message -> message.type() == ChatMessageType.MESSAGE).map(ChatMessageResponse::id).toList());
    Map<UUID, SentEmoticonResponse> emoticons = findEmoticons(messages.stream().map(ChatMessageResponse::emoticon), false);
    return messages.stream().map(message -> message.withAttachments(files.getOrDefault(message.id(), List.of()))
        .withEmoticon(message.emoticon() == null ? null : emoticons.get(message.emoticon().id()))).toList();
  }

  /** 아직 id만 있는 이모티콘에 그림을 채운다. 막은 묶음의 그림은 관리자에게만 준다 */
  Map<UUID, SentEmoticonResponse> findEmoticons(Stream<SentEmoticonResponse> emoticons, boolean forAdmin) {
    return emoticonService.findSent(emoticons.filter(Objects::nonNull).map(SentEmoticonResponse::id).distinct().toList(), forAdmin);
  }
}
