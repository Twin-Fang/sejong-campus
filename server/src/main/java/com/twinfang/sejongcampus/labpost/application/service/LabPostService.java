package com.twinfang.sejongcampus.labpost.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.PostDetailResponse;
import com.twinfang.sejongcampus.community.application.service.CommunityPostService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.coursealias.application.service.SearchQueryService;
import com.twinfang.sejongcampus.labpost.application.dto.request.LabPostRequest;
import com.twinfang.sejongcampus.labpost.application.dto.response.LabPostResponse;
import com.twinfang.sejongcampus.labpost.application.dto.response.LabPostSummaryResponse;
import com.twinfang.sejongcampus.labpost.core.LabPostType;
import com.twinfang.sejongcampus.labpost.core.LabTarget;
import com.twinfang.sejongcampus.labpost.infrastructure.repository.LabPostRepository;
import com.twinfang.sejongcampus.labpost.infrastructure.repository.LabPostRepository.Detail;
import com.twinfang.sejongcampus.labpost.infrastructure.repository.LabPostRepository.Filter;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository.KeyedProfessor;
import com.twinfang.sejongcampus.search.application.service.SimilarSearch;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

// 연구실 글은 커뮤니티 글이라 쓰기 제한과 내 글인지는 커뮤니티가 확인한다
@Service
@RequiredArgsConstructor
@Transactional
public class LabPostService {

  private final LabPostRepository labPostRepository;
  private final CommunityPostService communityPostService;
  private final ProfessorRepository professorRepository;
  private final SearchQueryService searchQueryService;
  private final SimilarSearch similarSearch;

  @Transactional(readOnly = true)
  public Page<LabPostSummaryResponse> getPosts(String query, String department, LabTarget target, LabPostType type,
      String professorKey, boolean openOnly, UUID memberId, int page, int size) {
    return labPostRepository.findPosts(searchQueryService.parse(query),
        new Filter(blankToNull(department), target, type, blankToNull(professorKey), openOnly), memberId, PageRequest.of(page, size));
  }

  // AI 서버를 기다리는 동안 DB 연결을 잡고 있지 않게 트랜잭션 없이 읽는다
  @Transactional(propagation = Propagation.NOT_SUPPORTED)
  public List<LabPostSummaryResponse> getSimilar(String query, String department, LabTarget target, LabPostType type,
      String professorKey, boolean openOnly, UUID memberId) {
    Filter filter = new Filter(blankToNull(department), target, type, blankToNull(professorKey), openOnly);
    return similarSearch.find(query, embedding -> labPostRepository.findSimilar(searchQueryService.parse(query), filter, embedding, memberId));
  }

  @Transactional(readOnly = true)
  public LabPostResponse getPost(UUID id, UUID memberId) {
    Detail detail = findPost(id, memberId);
    PostDetailResponse post = communityPostService.getPost(id, memberId);
    return new LabPostResponse(detail.post(), post.content(), detail.applyMethod(), post.mine(), post.liked(), post.likeCount(), post.files());
  }

  // 연구실을 사칭하기 어렵게 익명으로는 올리지 못한다
  public UUID create(UUID memberId, LabPostRequest request) {
    if (request.authorDisplay() == null || request.authorDisplay() == AuthorDisplay.ANONYMOUS) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "이름을 어떻게 보여 줄지 골라 주세요. 연구실 글은 익명으로 올릴 수 없어요.");
    }
    KeyedProfessor professor = findProfessor(request.professorKey());
    UUID id = communityPostService.create(memberId, new PostCreateRequest(
        LabPostRepository.BOARD_ID, request.title(), request.content(), request.authorDisplay(), request.fileIds()));
    labPostRepository.create(id, professor, request);
    return id;
  }

  // 교수가 목록에서 빠진 글도 고칠 수 있게, 연구실을 바꿀 때만 교수를 확인한다
  public void update(UUID id, UUID memberId, LabPostRequest request) {
    Detail detail = findPost(id, memberId);
    communityPostService.update(id, memberId, new PostUpdateRequest(
        LabPostRepository.BOARD_ID, request.title(), request.content(), request.fileIds()));
    labPostRepository.update(id, request);
    if (request.professorKey() != null && !request.professorKey().equals(detail.savedProfessorKey())) {
      labPostRepository.updateProfessor(id, findProfessor(request.professorKey()));
    }
  }

  private KeyedProfessor findProfessor(String professorKey) {
    return professorRepository.findByKey(professorKey)
        .orElseThrow(() -> new CustomException(ErrorCode.INVALID_REQUEST, "연구실을 목록에서 골라 주세요."));
  }

  private Detail findPost(UUID id, UUID memberId) {
    return labPostRepository.findPost(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private String blankToNull(String value) {
    return value == null || value.isBlank() ? null : value.strip();
  }
}
