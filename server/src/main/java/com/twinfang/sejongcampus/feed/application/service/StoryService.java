package com.twinfang.sejongcampus.feed.application.service;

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
import com.twinfang.sejongcampus.feed.application.dto.response.StoryStickerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryViewerResponse;
import com.twinfang.sejongcampus.feed.application.service.FeedNotifier.FeedLiked;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Author;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedWriter;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository.StoryRow;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.friend.application.service.FriendService;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class StoryService {

  private final StoryRepository storyRepository;
  private final FeedTargetRepository targetRepository;
  private final StoryStickerService stickerService;
  private final FeedAccess access;
  private final OfficialAccess officialAccess;
  private final CommunityRestrictionService restrictionService;
  private final FriendService friendService;
  private final ChatMessageService chatMessageService;
  private final FileService fileService;
  private final ApplicationEventPublisher eventPublisher;

  /** 내 것 다음에 안 본 것, 친구와 팔로우한 단체, 새것 순서로 준다 */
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
    if (request.accountId() != null) {
      officialAccess.requireWritable(request.accountId(), memberId);
    }
    UUID id = storyRepository.create(FeedWriter.of(memberId, request.accountId()), request.content().strip(),
        FeedWriter.audienceOf(request.accountId(), request.audience()));
    fileService.replace(FilePurpose.STORY_IMAGE, id, memberId, List.of(request.photoId()));
    stickerService.create(id, memberId, request.accountId(), request.stickers());
    return id;
  }

  public void delete(UUID id, UUID memberId) {
    access.requireMine(FeedTarget.STORY, id, memberId);
    targetRepository.delete(FeedTarget.STORY, id, memberId);
    fileService.deleteAll(FilePurpose.STORY_IMAGE, id, true);
  }

  public void view(UUID id, UUID memberId) {
    if (!access.requireVisible(FeedTarget.STORY, id, memberId).mine()) {
      storyRepository.view(id, memberId);
    }
  }

  /** 단체의 스토리는 글처럼 알리지 않는다 */
  public void like(UUID id, UUID memberId) {
    Author author = access.requireOthers(FeedTarget.STORY, id, memberId);
    if (storyRepository.like(id, memberId) && author.accountId() == null) {
      eventPublisher.publishEvent(new FeedLiked(FeedTarget.STORY, id, author.memberId()));
    }
  }

  public void unlike(UUID id, UUID memberId) {
    storyRepository.unlike(id, memberId);
  }

  @Transactional(readOnly = true)
  public List<StoryViewerResponse> getViewers(UUID id, UUID memberId) {
    access.requireMine(FeedTarget.STORY, id, memberId);
    return storyRepository.findViewers(id, memberId);
  }

  /** 친구 채팅방에 답장을 보내고 그 방의 id를 준다. 사진은 남기지 않고 스토리를 가리키기만 해서, 스토리가 사라지면 함께 보이지 않는다 */
  public UUID reply(UUID id, UUID memberId, StoryReplyRequest request) {
    Author author = access.requireOthers(FeedTarget.STORY, id, memberId);
    if (author.accountId() != null) {
      throw new CustomException(ErrorCode.OFFICIAL_NO_REPLY);
    }
    UUID roomId = friendService.openChat(memberId, author.memberId());
    chatMessageService.replyToStory(roomId, memberId, request.clientMessageId(), request.content(), id);
    return roomId;
  }

  private List<StoryGroupResponse> toGroups(List<StoryRow> rows, UUID viewerId) {
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.STORY_IMAGE, rows.stream().map(row -> row.story().id()).toList());
    Map<UUID, List<StoryStickerResponse>> stickers = stickerService.findByStories(rows.stream().map(row -> row.story().id()).toList(),
        rows.stream().filter(StoryRow::mine).map(row -> row.story().id()).toList(), viewerId);
    Set<UUID> near = rows.stream().filter(StoryRow::near).map(row -> row.author().memberId()).collect(Collectors.toSet());
    return rows.stream().collect(Collectors.groupingBy(StoryRow::author)).values().stream()
        .map(group -> toGroup(group, files, stickers))
        .sorted(Comparator.comparing((StoryGroupResponse group) -> group.mine() && group.author().official() == null).reversed()
            .thenComparing(StoryGroupResponse::seen)
            .thenComparing(group -> near.contains(group.author().memberId()), Comparator.reverseOrder())
            .thenComparing(group -> group.stories().getLast().createdAt(), Comparator.reverseOrder()))
        .toList();
  }

  private StoryGroupResponse toGroup(List<StoryRow> rows, Map<UUID, List<FileResponse>> files, Map<UUID, List<StoryStickerResponse>> stickers) {
    List<StoryResponse> stories = rows.stream().map(StoryRow::story)
        .map(story -> story.with(FeedPhotoResponse.ofStory(story.id(), files.get(story.id()).getFirst().id()), stickers.getOrDefault(story.id(), List.of()))).toList();
    StoryRow first = rows.getFirst();
    return new StoryGroupResponse(first.author(), first.mine(), first.friend(), stories.stream().allMatch(StoryResponse::seen), stories);
  }
}
