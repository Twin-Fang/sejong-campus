package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedPostCreateRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedPostUpdateRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPageResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPhotoResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPostResponse;
import com.twinfang.sejongcampus.feed.application.service.FeedNotifier.FeedPostLiked;
import com.twinfang.sejongcampus.feed.core.FeedCursor;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedPostRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedPostRepository.Row;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Author;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedWriter;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import com.twinfang.sejongcampus.official.application.service.OfficialNotices;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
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
public class FeedPostService {

  private final FeedPostRepository postRepository;
  private final FeedTargetRepository targetRepository;
  private final FeedAccess access;
  private final OfficialAccess officialAccess;
  private final OfficialNotices officialNotices;
  private final CommunityRestrictionService restrictionService;
  private final FileService fileService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public FeedPageResponse getPosts(UUID viewerId, String cursor, int size) {
    return toPage(postRepository.findPosts(viewerId, null, FeedCursor.parse(cursor), size + 1), size);
  }

  @Transactional(readOnly = true)
  public FeedPageResponse getMemberPosts(UUID authorId, UUID viewerId, String cursor, int size) {
    return toPage(postRepository.findPosts(viewerId, authorId, FeedCursor.parse(cursor), size + 1), size);
  }

  @Transactional(readOnly = true)
  public FeedPageResponse getSavedPosts(UUID viewerId, String cursor, int size) {
    return toPage(postRepository.findSaved(viewerId, FeedCursor.parse(cursor), size + 1), size);
  }

  @Transactional(readOnly = true)
  public FeedPostResponse getPost(UUID id, UUID viewerId) {
    return postRepository.findPost(id, viewerId).map(post -> withPhotos(List.of(post)).getFirst())
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  @Transactional(readOnly = true)
  public StoredFile getPhoto(UUID id, UUID photoId, UUID viewerId) {
    access.requireVisible(FeedTarget.FEED_POST, id, viewerId);
    return fileService.getAttached(FilePurpose.FEED_IMAGE, id, photoId);
  }

  public UUID create(UUID memberId, FeedPostCreateRequest request) {
    restrictionService.requireWritable(memberId);
    OfficialAccount account = request.accountId() == null ? null : officialAccess.requireWritable(request.accountId(), memberId);
    UUID id = postRepository.create(FeedWriter.of(memberId, request.accountId()), request.content().strip(), request.ratio(),
        FeedWriter.audienceOf(request.accountId(), request.audience()));
    fileService.replace(FilePurpose.FEED_IMAGE, id, memberId, request.photoIds());
    if (account != null) {
      officialNotices.notifyPosted(account, id, memberId);
    }
    return id;
  }

  public void update(UUID id, UUID memberId, FeedPostUpdateRequest request) {
    restrictionService.requireWritable(memberId);
    Author author = access.requireMine(FeedTarget.FEED_POST, id, memberId);
    postRepository.update(id, request.content().strip(), FeedWriter.audienceOf(author.accountId(), request.audience()));
  }

  public void delete(UUID id, UUID memberId) {
    access.requireMine(FeedTarget.FEED_POST, id, memberId);
    targetRepository.delete(FeedTarget.FEED_POST, id, memberId);
    fileService.deleteAll(FilePurpose.FEED_IMAGE, id, true);
  }

  /** 단체의 글은 좋아요가 많아 알리지 않는다 */
  public void like(UUID id, UUID memberId) {
    Author author = access.requireVisible(FeedTarget.FEED_POST, id, memberId);
    if (postRepository.like(id, memberId) && author.accountId() == null && !author.mine()) {
      eventPublisher.publishEvent(new FeedPostLiked(id, author.memberId()));
    }
  }

  public void unlike(UUID id, UUID memberId) {
    postRepository.unlike(id, memberId);
  }

  public void save(UUID id, UUID memberId) {
    access.requireVisible(FeedTarget.FEED_POST, id, memberId);
    postRepository.save(id, memberId);
  }

  public void unsave(UUID id, UUID memberId) {
    postRepository.unsave(id, memberId);
  }

  // 하나 더 읽어서 다음이 있는지 본다
  private FeedPageResponse toPage(List<Row> rows, int size) {
    List<Row> page = rows.stream().limit(size).toList();
    return new FeedPageResponse(withPhotos(page.stream().map(Row::post).toList()), rows.size() > size ? page.getLast().cursor().toString() : null);
  }

  private List<FeedPostResponse> withPhotos(List<FeedPostResponse> posts) {
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.FEED_IMAGE, posts.stream().map(FeedPostResponse::id).toList());
    return posts.stream().map(post -> post.withPhotos(files.getOrDefault(post.id(), List.of()).stream()
        .map(file -> new FeedPhotoResponse(file.id(), "/api/feed/posts/" + post.id() + "/photos/" + file.id())).toList())).toList();
  }
}
