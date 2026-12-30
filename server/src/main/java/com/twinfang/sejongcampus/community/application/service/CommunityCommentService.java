package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.CommentCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.CommentUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CommentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.MyCommentResponse;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.application.service.CommunityPushNotifier.CommentCreated;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityCommentRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityCommentRepository.CommentRow;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityNotificationRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityPostRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class CommunityCommentService {

  private final CommunityPostRepository postRepository;
  private final CommunityCommentRepository commentRepository;
  private final CommunityNotificationRepository notificationRepository;
  private final CommunityRestrictionService restrictionService;
  private final CommunityLikeGuard likeGuard;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public List<CommentResponse> getComments(UUID postId, UUID memberId) {
    requirePost(postId, memberId);
    List<CommentRow> rows = commentRepository.findComments(postId, memberId);
    Map<UUID, List<CommentResponse>> replies = rows.stream()
        .filter(row -> row.parentId() != null)
        .collect(Collectors.groupingBy(CommentRow::parentId, Collectors.mapping(CommentRow::comment, Collectors.toList())));
    return rows.stream()
        .filter(row -> row.parentId() == null)
        .map(row -> row.comment().withReplies(replies.getOrDefault(row.comment().id(), List.of())))
        .toList();
  }

  @Transactional(readOnly = true)
  public Page<MyCommentResponse> getMyComments(UUID memberId, int page, int size) {
    return commentRepository.findMine(memberId, PageRequest.of(page, size));
  }

  public UUID create(UUID postId, UUID memberId, CommentCreateRequest request) {
    restrictionService.requireWritable(memberId);
    requirePost(postId, memberId);
    if (request.parentId() != null && !commentRepository.canReply(postId, request.parentId(), memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    UUID commentId = commentRepository.create(postId, memberId, request)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    notificationRepository.create(commentId);
    eventPublisher.publishEvent(new CommentCreated(commentId));
    return commentId;
  }

  public void update(UUID commentId, UUID memberId, CommentUpdateRequest request) {
    restrictionService.requireWritable(memberId);
    requireComment(commentId, memberId);
    requireMine(commentRepository.update(commentId, memberId, request.content()));
  }

  public void delete(UUID commentId, UUID memberId) {
    requireComment(commentId, memberId);
    requireMine(commentRepository.delete(commentId, memberId));
  }

  public void like(UUID commentId, UUID memberId) {
    requireComment(commentId, memberId);
    likeGuard.requireOthers(CommunityTarget.COMMENT, commentId, memberId);
    commentRepository.like(commentId, memberId);
  }

  public void unlike(UUID commentId, UUID memberId) {
    commentRepository.unlike(commentId, memberId);
  }

  private void requirePost(UUID postId, UUID memberId) {
    if (!postRepository.isVisible(postId, memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private void requireComment(UUID commentId, UUID memberId) {
    if (!commentRepository.isVisible(commentId, memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private void requireMine(boolean changed) {
    if (!changed) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }
}
