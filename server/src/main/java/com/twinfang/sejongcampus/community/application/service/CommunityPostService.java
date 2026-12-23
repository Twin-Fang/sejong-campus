package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostDetailResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostSummaryResponse;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityPostRepository;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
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
  private final CommunityRestrictionService restrictionService;
  private final CommunityLikeReward likeReward;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public List<BoardResponse> getBoards() {
    return postRepository.findBoards();
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getPosts(UUID boardId, String query, UUID memberId, int page, int size) {
    String keyword = query == null || query.isBlank() ? null : query.strip();
    return postRepository.findPosts(boardId, keyword, null, memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getMyPosts(UUID memberId, int page, int size) {
    return postRepository.findPosts(null, null, memberId, memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public List<PostSummaryResponse> getPopular(UUID memberId) {
    return postRepository.findPopular(memberId, POPULAR_COUNT);
  }

  @Transactional(readOnly = true)
  public PostDetailResponse getPost(UUID postId, UUID memberId) {
    return postRepository.findPost(postId, memberId)
        .map(post -> post.withFiles(fileService.findByTargets(FilePurpose.COMMUNITY_ATTACHMENT, List.of(postId)).getOrDefault(postId, List.of())))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // 글을 볼 수 있는 학생만 붙인 파일을 받는다
  @Transactional(readOnly = true)
  public StoredFile getFile(UUID postId, UUID fileId, UUID memberId) {
    requirePost(postId, memberId);
    return fileService.getAttached(FilePurpose.COMMUNITY_ATTACHMENT, postId, fileId);
  }

  public UUID create(UUID memberId, PostCreateRequest request) {
    restrictionService.requireWritable(memberId);
    requireBoard(request.boardId());
    UUID postId = postRepository.create(memberId, request);
    if (request.fileIds() != null) {
      fileService.replace(FilePurpose.COMMUNITY_ATTACHMENT, postId, memberId, request.fileIds());
    }
    return postId;
  }

  public void update(UUID postId, UUID memberId, PostUpdateRequest request) {
    restrictionService.requireWritable(memberId);
    requirePost(postId, memberId);
    requireBoard(request.boardId());
    requireMine(postRepository.update(postId, memberId, request));
    if (request.fileIds() != null) {
      fileService.replace(FilePurpose.COMMUNITY_ATTACHMENT, postId, memberId, request.fileIds());
    }
  }

  public void delete(UUID postId, UUID memberId) {
    requirePost(postId, memberId);
    requireMine(postRepository.delete(postId, memberId));
    fileService.deleteAll(FilePurpose.COMMUNITY_ATTACHMENT, postId);
  }

  public void like(UUID postId, UUID memberId) {
    requirePost(postId, memberId);
    postRepository.like(postId, memberId);
    likeReward.give(CommunityTarget.POST, postId, memberId);
  }

  public void unlike(UUID postId, UUID memberId) {
    postRepository.unlike(postId, memberId);
  }

  private void requireBoard(UUID boardId) {
    if (!postRepository.existsBoard(boardId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private void requirePost(UUID postId, UUID memberId) {
    if (!postRepository.isVisible(postId, memberId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  private void requireMine(boolean changed) {
    if (!changed) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }
}
