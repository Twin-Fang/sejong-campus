package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatShareResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatShareSource;
import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPhotoResponse;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedShareRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedShareRepository.Card;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅으로 보낸 글과 스토리의 카드 */
@Component
@RequiredArgsConstructor
class FeedShareSource implements ChatShareSource {

  private final FeedShareRepository shareRepository;
  private final FileService fileService;

  @Override
  public Map<UUID, ChatShareResponse> findVisible(ChatShareType type, Collection<UUID> ids, UUID viewerId) {
    List<Card> cards = shareRepository.findVisible(toTarget(type), ids, viewerId);
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(purpose(type),
        cards.stream().map(Card::id).toList());
    return cards.stream().collect(Collectors.toMap(Card::id, card -> toResponse(type, card, files.getOrDefault(card.id(), List.of()))));
  }

  @Override
  public Set<UUID> findViewers(ChatShareType type, UUID id, Collection<UUID> memberIds) {
    return Set.copyOf(shareRepository.findViewers(toTarget(type), id, memberIds));
  }

  @Override
  public Map<UUID, AdminChatShareResponse> findForAdmin(ChatShareType type, Collection<UUID> ids) {
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(purpose(type), ids);
    // 학생이 지운 글에 남긴 사진
    Map<UUID, List<FileResponse>> kept = fileService.findKept(ids);
    return shareRepository.findForAdmin(type, toTarget(type), ids).stream().collect(Collectors.toMap(AdminChatShareResponse::id,
        share -> share.withPhoto((share.deletedAt() == null ? files : kept).getOrDefault(share.id(), List.of()).stream().findFirst().orElse(null))));
  }

  private FilePurpose purpose(ChatShareType type) {
    return type == ChatShareType.STORY ? FilePurpose.STORY_IMAGE : FilePurpose.FEED_IMAGE;
  }

  private ChatShareResponse toResponse(ChatShareType type, Card card, List<FileResponse> files) {
    FeedMemberResponse author = card.author();
    String photoPath = files.stream().findFirst().map(FileResponse::id)
        .map(photoId -> type == ChatShareType.STORY ? FeedPhotoResponse.ofStory(card.id(), photoId) : FeedPhotoResponse.ofPost(card.id(), photoId))
        .map(FeedPhotoResponse::path).orElse(null);
    return new ChatShareResponse(type, card.id(), author.memberId(), author.name(), author.avatar(), author.photoUrl(), author.official() != null,
        author.official() == null ? null : author.official().logoUrl(), photoPath, card.content());
  }

  private FeedTarget toTarget(ChatShareType type) {
    return type == ChatShareType.STORY ? FeedTarget.STORY : FeedTarget.FEED_POST;
  }
}
