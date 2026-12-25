package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatStoryResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatStorySource;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPhotoResponse;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅의 스토리 답장에 붙는 작은 사진 */
@Component
@RequiredArgsConstructor
class StoryReplySource implements ChatStorySource {

  private final StoryRepository storyRepository;
  private final FileService fileService;

  @Override
  public Map<UUID, ChatStoryResponse> findVisible(Collection<UUID> storyIds, UUID viewerId) {
    Map<UUID, UUID> authors = storyRepository.findVisibleAuthors(storyIds, viewerId);
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.STORY_IMAGE, authors.keySet());
    return authors.entrySet().stream().collect(Collectors.toMap(Map.Entry::getKey, entry -> new ChatStoryResponse(entry.getKey(), entry.getValue(),
        FeedPhotoResponse.ofStory(entry.getKey(), files.get(entry.getKey()).getFirst().id()).path())));
  }
}
