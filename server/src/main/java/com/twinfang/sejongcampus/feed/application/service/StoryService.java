package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.chat.application.dto.request.ChatMessageRequest;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.feed.application.dto.request.StoryCreateRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.StoryReplyRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPhotoResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryGroupResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryViewerResponse;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository.StoryRow;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.friend.application.service.FriendService;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class StoryService {

  private static final String REPLY_MARK = "스토리에 답장했어요\n\n";

  private final StoryRepository storyRepository;
  private final FeedTargetRepository targetRepository;
  private final FeedAccess access;
  private final CommunityRestrictionService restrictionService;
  private final FriendService friendService;
  private final ChatMessageService chatMessageService;
  private final FileService fileService;

  /** 내 것 다음에 안 본 것, 친구, 새것 순서로 준다 */
  @Transactional(readOnly = true)
  public List<StoryGroupResponse> getStories(UUID viewerId) {
    return toGroups(storyRepository.find(viewerId, null), viewerId);
  }

  @Transactional(readOnly = true)
  public StoryGroupResponse getMemberStories(UUID authorId, UUID viewerId) {
    return toGroups(storyRepository.find(viewerId, authorId), viewerId).stream().findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  @Transactional(readOnly = true)
  public StoredFile getPhoto(UUID id, UUID photoId, UUID viewerId) {
    access.requireVisible(FeedTarget.STORY, id, viewerId);
    return fileService.getAttached(FilePurpose.STORY_IMAGE, id, photoId);
  }

  public UUID create(UUID memberId, StoryCreateRequest request) {
    restrictionService.requireWritable(memberId);
    UUID id = storyRepository.create(memberId, request.content().strip(), request.audience());
    fileService.replace(FilePurpose.STORY_IMAGE, id, memberId, List.of(request.photoId()));
    return id;
  }

  public void delete(UUID id, UUID memberId) {
    access.requireMine(FeedTarget.STORY, id, memberId);
    targetRepository.delete(FeedTarget.STORY, id);
    fileService.deleteAll(FilePurpose.STORY_IMAGE, id, true);
  }

  public void view(UUID id, UUID memberId) {
    if (!access.requireVisible(FeedTarget.STORY, id, memberId).equals(memberId)) {
      storyRepository.view(id, memberId);
    }
  }

  @Transactional(readOnly = true)
  public List<StoryViewerResponse> getViewers(UUID id, UUID memberId) {
    access.requireMine(FeedTarget.STORY, id, memberId);
    return storyRepository.findViewers(id, memberId);
  }

  /** 친구 채팅방에 답장을 보내고 그 방의 id를 준다. 스토리는 곧 사라지므로 사진을 함께 남기지 않는다 */
  public UUID reply(UUID id, UUID memberId, StoryReplyRequest request) {
    UUID roomId = friendService.openChat(memberId, access.requireOthers(FeedTarget.STORY, id, memberId));
    chatMessageService.send(roomId, memberId, new ChatMessageRequest(request.clientMessageId(), REPLY_MARK + request.content().strip(), null, null));
    return roomId;
  }

  private List<StoryGroupResponse> toGroups(List<StoryRow> rows, UUID viewerId) {
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.STORY_IMAGE, rows.stream().map(row -> row.story().id()).toList());
    return rows.stream().collect(Collectors.groupingBy(StoryRow::author)).entrySet().stream()
        .map(entry -> toGroup(entry.getKey(), entry.getValue(), files, viewerId))
        .sorted(Comparator.comparing(StoryGroupResponse::mine).reversed()
            .thenComparing(StoryGroupResponse::seen)
            .thenComparing(StoryGroupResponse::friend, Comparator.reverseOrder())
            .thenComparing(group -> group.stories().getLast().createdAt(), Comparator.reverseOrder()))
        .toList();
  }

  private StoryGroupResponse toGroup(FeedMemberResponse author, List<StoryRow> rows, Map<UUID, List<FileResponse>> files, UUID viewerId) {
    List<StoryResponse> stories = rows.stream().map(StoryRow::story).map(story -> {
      UUID photoId = files.get(story.id()).getFirst().id();
      return story.withPhoto(new FeedPhotoResponse(photoId, "/api/stories/" + story.id() + "/photos/" + photoId));
    }).toList();
    return new StoryGroupResponse(author, author.memberId().equals(viewerId), rows.getFirst().friend(), stories.stream().allMatch(StoryResponse::seen), stories);
  }
}
