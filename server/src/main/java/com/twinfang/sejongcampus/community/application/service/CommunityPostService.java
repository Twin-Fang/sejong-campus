package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostDetailResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostSummaryResponse;
import com.twinfang.sejongcampus.community.core.BoardSpace;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityPostRepository;
import com.twinfang.sejongcampus.coursealias.application.service.SearchQueryService;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository;
import com.twinfang.sejongcampus.labpost.infrastructure.repository.LabPostRepository;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository;
import com.twinfang.sejongcampus.search.application.service.SimilarSearch;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class CommunityPostService {

  private static final int POPULAR_COUNT = 3;
  // 가격이나 지원 방법처럼 따로 받는 값이 있어 전용 API로만 쓰는 게시판
  private static final Set<UUID> DEDICATED_BOARD_IDS = Set.of(MarketItemRepository.BOARD_ID, LabPostRepository.BOARD_ID, GatherRepository.BOARD_ID);

  private final CommunityPostRepository postRepository;
  private final CommunityRestrictionService restrictionService;
  private final CommunityLikeGuard likeGuard;
  private final FileService fileService;
  private final SearchQueryService searchQueryService;
  private final SimilarSearch similarSearch;

  @Transactional(readOnly = true)
  public List<BoardResponse> getBoards(UUID memberId) {
    return postRepository.findBoards(memberId);
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getPosts(BoardSpace space, UUID boardId, String query, UUID memberId, int page, int size) {
    return postRepository.findPosts(space, boardId, searchQueryService.parse(query), null, memberId, PageRequest.of(page, size));
  }

  // AI 서버를 기다리는 동안 DB 연결을 잡고 있지 않게 트랜잭션 없이 읽는다
  @Transactional(propagation = Propagation.NOT_SUPPORTED)
  public List<PostSummaryResponse> getSimilar(BoardSpace space, UUID boardId, String query, UUID memberId) {
    return similarSearch.find(query, embedding -> postRepository.findSimilar(space, boardId, searchQueryService.parse(query), embedding, memberId));
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getMyPosts(UUID memberId, int page, int size) {
    return postRepository.findPosts(null, null, searchQueryService.parse(null), memberId, memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<PostSummaryResponse> getScraps(UUID memberId, int page, int size) {
    return postRepository.findScraps(memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public List<PostSummaryResponse> getPopular(BoardSpace space, UUID excludeId, UUID memberId) {
    return postRepository.findPopular(space, excludeId, memberId, POPULAR_COUNT);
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

  public UUID createGeneral(UUID memberId, PostCreateRequest request) {
    requireGeneralBoard(request.boardId());
    requireWritableBoard(request.boardId(), memberId);
    return create(memberId, request);
  }

  public void updateGeneral(UUID postId, UUID memberId, PostUpdateRequest request) {
    UUID boardId = getPost(postId, memberId).boardId();
    requireGeneralBoard(boardId);
    requireGeneralBoard(request.boardId());
    // 해가 바뀌어도 전에 쓴 글은 그 게시판에서 고칠 수 있다
    if (!boardId.equals(request.boardId())) {
      requireWritableBoard(request.boardId(), memberId);
    }
    update(postId, memberId, request);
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
    fileService.deleteAll(FilePurpose.COMMUNITY_ATTACHMENT, postId, true);
    fileService.deleteAll(FilePurpose.MARKET_IMAGE, postId, true);
  }

  public void like(UUID postId, UUID memberId) {
    requirePost(postId, memberId);
    likeGuard.requireOthers(CommunityTarget.POST, postId, memberId);
    postRepository.like(postId, memberId);
  }

  public void unlike(UUID postId, UUID memberId) {
    postRepository.unlike(postId, memberId);
  }

  public void scrap(UUID postId, UUID memberId) {
    requirePost(postId, memberId);
    if (!postRepository.scrap(postId, memberId)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "커뮤니티 글만 스크랩할 수 있어요.");
    }
  }

  public void unscrap(UUID postId, UUID memberId) {
    postRepository.unscrap(postId, memberId);
  }

  private void requireGeneralBoard(UUID boardId) {
    if (DEDICATED_BOARD_IDS.contains(boardId)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "장터, 같이 하기, 연구실 모집 글은 각 화면에서 쓰거나 고칠 수 있어요.");
    }
  }

  private void requireWritableBoard(UUID boardId, UUID memberId) {
    requireBoard(boardId);
    if (!postRepository.isWritableBoard(boardId, memberId)) {
      throw new CustomException(ErrorCode.FRESHMAN_BOARD_ONLY);
    }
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
