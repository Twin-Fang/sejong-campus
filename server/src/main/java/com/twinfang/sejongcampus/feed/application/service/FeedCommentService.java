package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.CommentUpdateRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedCommentCreateRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedCommentResponse;
import com.twinfang.sejongcampus.feed.application.service.FeedNotifier.FeedCommentCreated;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedCommentRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedCommentRepository.CommentRow;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedWriter;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class FeedCommentService {

  private final FeedCommentRepository commentRepository;
  private final FeedTargetRepository targetRepository;
  private final FeedAccess access;
  private final OfficialAccess officialAccess;
  private final CommunityRestrictionService restrictionService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public List<FeedCommentResponse> getComments(UUID postId, UUID viewerId) {
    access.requireVisible(FeedTarget.FEED_POST, postId, viewerId);
    List<CommentRow> rows = commentRepository.findComments(postId, viewerId);
    Map<UUID, List<FeedCommentResponse>> replies = rows.stream()
        .filter(row -> row.parentId() != null)
        .collect(Collectors.groupingBy(CommentRow::parentId, Collectors.mapping(CommentRow::comment, Collectors.toList())));
    return rows.stream()
        .filter(row -> row.parentId() == null)
        .map(row -> row.comment().withReplies(replies.getOrDefault(row.comment().id(), List.of())))
        .toList();
  }

  public UUID create(UUID postId, UUID memberId, FeedCommentCreateRequest request) {
    restrictionService.requireWritable(memberId);
    access.requireVisible(FeedTarget.FEED_POST, postId, memberId);
    if (request.parentId() != null) {
      access.requireVisible(FeedTarget.FEED_COMMENT, request.parentId(), memberId);
      if (!commentRepository.isTopLevel(request.parentId(), postId)) {
        throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
      }
    }
    if (request.accountId() != null) {
      officialAccess.requireWritable(request.accountId(), memberId);
      if (!commentRepository.isOpenTo(postId, request.accountId())) {
        throw new CustomException(ErrorCode.OFFICIAL_COMMENT_CLOSED);
      }
    }
    UUID id = commentRepository.create(postId, FeedWriter.of(memberId, request.accountId()), request.parentId(), request.content().strip());
    eventPublisher.publishEvent(new FeedCommentCreated(id));
    return id;
  }

  public void update(UUID id, UUID memberId, CommentUpdateRequest request) {
    restrictionService.requireWritable(memberId);
    access.requireMine(FeedTarget.FEED_COMMENT, id, memberId);
    commentRepository.update(id, request.content().strip());
  }

  public void delete(UUID id, UUID memberId) {
    access.requireMine(FeedTarget.FEED_COMMENT, id, memberId);
    targetRepository.delete(FeedTarget.FEED_COMMENT, id, memberId);
  }

  public void like(UUID id, UUID memberId) {
    access.requireVisible(FeedTarget.FEED_COMMENT, id, memberId);
    commentRepository.like(id, memberId);
  }

  public void unlike(UUID id, UUID memberId) {
    commentRepository.unlike(id, memberId);
  }
}
