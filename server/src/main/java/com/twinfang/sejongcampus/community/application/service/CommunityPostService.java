package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostDetailResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostSummaryResponse;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityPostRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class CommunityPostService {

  private static final int POPULAR_COUNT = 3;

  private final CommunityPostRepository postRepository;

  @Transactional(readOnly = true)
  public List<BoardResponse> getBoards() {
    return postRepository.findBoards();
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getPosts(UUID boardId, String query, int page, int size) {
    String keyword = query == null || query.isBlank() ? null : query.strip();
    return postRepository.findPosts(boardId, keyword, null, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getMyPosts(UUID memberId, int page, int size) {
    return postRepository.findPosts(null, null, memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public List<PostSummaryResponse> getPopular() {
    return postRepository.findPopular(POPULAR_COUNT);
  }

  @Transactional(readOnly = true)
  public PostDetailResponse getPost(UUID postId, UUID memberId) {
    return postRepository.findPost(postId, memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  public UUID create(UUID memberId, PostCreateRequest request) {
    requireBoard(request.boardId());
    return postRepository.create(memberId, request);
  }

  public void update(UUID postId, UUID memberId, PostUpdateRequest request) {
    requirePost(postId);
    requireBoard(request.boardId());
    requireMine(postRepository.update(postId, memberId, request));
  }

  public void delete(UUID postId, UUID memberId) {
    requirePost(postId);
    requireMine(postRepository.delete(postId, memberId));
  }

  public void like(UUID postId, UUID memberId) {
    requirePost(postId);
    postRepository.like(postId, memberId);
  }

  public void unlike(UUID postId, UUID memberId) {
    postRepository.unlike(postId, memberId);
  }

  private void requireBoard(UUID boardId) {
    if (!postRepository.existsBoard(boardId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private void requirePost(UUID postId) {
    if (!postRepository.exists(postId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private void requireMine(boolean changed) {
    if (!changed) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }
}
