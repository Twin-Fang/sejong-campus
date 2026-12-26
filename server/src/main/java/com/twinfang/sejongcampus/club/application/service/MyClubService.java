package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubIntroductionRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MyClubsResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class MyClubService {

  private final ClubRepository clubRepository;
  private final ClubPostRepository postRepository;
  private final ClubApplicationRepository applicationRepository;
  private final ClubRecruitApplicationRepository recruitApplicationRepository;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubJoinRequestRepository joinRequestRepository;
  private final ClubService clubService;
  private final ClubImages clubImages;
  private final ClubAccess clubAccess;

  public MyClubsResponse getMine(UUID memberId) {
    clubMemberRepository.createCode(memberId, ClubCodes.create());
    return new MyClubsResponse(clubMemberRepository.findSaved(memberId), clubMemberRepository.findJoined(memberId),
        joinRequestRepository.findWaiting(memberId),
        clubMemberRepository.findManaged(memberId),
        applicationRepository.findByMemberIdOrderByCreatedAtDescId(memberId).stream().map(MyClubsResponse.Application::from).toList(),
        clubMemberRepository.getCode(memberId));
  }

  public void save(UUID clubId, UUID memberId) {
    requireClub(clubId);
    clubMemberRepository.save(clubId, memberId);
  }

  public void unsave(UUID clubId, UUID memberId) {
    clubMemberRepository.unsave(clubId, memberId);
  }

  public void apply(UUID memberId, ClubApplicationRequest request) {
    requireClub(request.clubId());
    if (clubMemberRepository.findGrade(request.clubId(), memberId).isPresent()) {
      throw new CustomException(ErrorCode.CLUB_ALREADY_MANAGER);
    }
    if (applicationRepository.existsByClubIdAndMemberIdAndStatus(request.clubId(), memberId, ClubApplicationStatus.PENDING)) {
      throw new CustomException(ErrorCode.CLUB_APPLICATION_PENDING);
    }
    applicationRepository.save(new ClubApplication(memberId, request));
  }

  public ClubResponse getManaged(UUID clubId, UUID memberId) {
    clubAccess.requireManager(clubId, memberId);
    return clubService.getClubWithHidden(clubId);
  }

  public ClubResponse introduce(UUID clubId, UUID memberId, ClubIntroductionRequest request) {
    clubAccess.requireManager(clubId, memberId);
    clubRepository.findById(clubId).orElseThrow(this::notFound).introduce(request);
    clubImages.replace(FilePurpose.CLUB_LOGO, clubId, memberId, request.logoFileId());
    return clubService.getClubWithHidden(clubId);
  }

  public ClubResponse createPost(UUID clubId, UUID memberId, ClubPostRequest request) {
    return createPost(clubId, clubAccess.asManager(clubId, memberId), request);
  }

  public ClubResponse updatePost(UUID clubId, UUID postId, UUID memberId, ClubPostRequest request) {
    return updatePost(clubId, postId, clubAccess.asManager(clubId, memberId), request);
  }

  public void deletePost(UUID clubId, UUID postId, UUID memberId) {
    clubAccess.requireManager(clubId, memberId);
    deletePost(clubId, postId);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  ClubResponse createPost(UUID clubId, Viewer manager, ClubPostRequest request) {
    clubMemberRepository.keepJoinClosed(clubId);
    ClubPost post = postRepository.save(new ClubPost(clubId, manager.memberId(), request));
    clubImages.replace(FilePurpose.CLUB_POST_IMAGE, post.getId(), manager.memberId(), request.imageFileId());
    return clubService.getClubWithHidden(clubId);
  }

  ClubResponse updatePost(UUID clubId, UUID postId, Viewer manager, ClubPostRequest request) {
    clubMemberRepository.keepJoinClosed(clubId);
    ClubPost post = findPost(clubId, postId);
    if (post.getType() != request.type()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "모집 글과 소식은 서로 바꿀 수 없어요. 새로 써 주세요.");
    }
    if (post.changesForm(request) && recruitApplicationRepository.existsByPostId(postId)) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_STARTED);
    }
    post.update(request);
    clubImages.replace(FilePurpose.CLUB_POST_IMAGE, postId, manager.memberId(), request.imageFileId());
    return clubService.getClubWithHidden(clubId);
  }

  void deletePost(UUID clubId, UUID postId) {
    clubMemberRepository.keepJoinClosed(clubId);
    ClubPost post = findPost(clubId, postId);
    if (recruitApplicationRepository.existsByPostIdAndResultSentAtIsNull(postId)) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_RESULT_FIRST);
    }
    // 쓴 운영진이 이미 탈퇴했으면 남기지 않는다
    boolean keep = post.getMemberId() != null;
    clubImages.delete(FilePurpose.CLUB_POST_IMAGE, postId, keep);
    if (keep) {
      post.delete();
    } else {
      postRepository.delete(post);
    }
  }

  private ClubPost findPost(UUID clubId, UUID postId) {
    return postRepository.findByIdAndClubId(postId, clubId).orElseThrow(this::notFound);
  }

  private void requireClub(UUID clubId) {
    if (!clubRepository.existsById(clubId)) {
      throw notFound();
    }
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
