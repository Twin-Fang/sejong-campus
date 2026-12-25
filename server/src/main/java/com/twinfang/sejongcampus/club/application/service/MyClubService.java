package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubIntroductionRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubTransferRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MyClubsResponse;
import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.security.SecureRandom;
import java.util.Locale;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class MyClubService {

  // 헷갈리는 0, O, 1, I, L은 뺀다
  private static final String CODE_LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
  private static final int CODE_LENGTH = 8;

  private final SecureRandom random = new SecureRandom();
  private final ClubRepository clubRepository;
  private final ClubPostRepository postRepository;
  private final ClubApplicationRepository applicationRepository;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubService clubService;
  private final ClubImages clubImages;
  private final ClubAccess clubAccess;
  private final ClubChatService clubChatService;

  public MyClubsResponse getMine(UUID memberId) {
    clubMemberRepository.createCode(memberId, newCode());
    return new MyClubsResponse(clubMemberRepository.findSaved(memberId), clubMemberRepository.findJoined(memberId),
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
    if (clubMemberRepository.findRole(request.clubId(), memberId).isPresent()) {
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
    clubAccess.requireManager(clubId, memberId);
    ClubPost post = postRepository.save(new ClubPost(clubId, memberId, request));
    clubImages.replace(FilePurpose.CLUB_POST_IMAGE, post.getId(), memberId, request.imageFileId());
    return clubService.getClubWithHidden(clubId);
  }

  public ClubResponse updatePost(UUID clubId, UUID postId, UUID memberId, ClubPostRequest request) {
    ClubPost post = findPost(clubId, postId, memberId);
    if (post.getType() != request.type()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "모집 글과 소식은 서로 바꿀 수 없어요. 새로 써 주세요.");
    }
    post.update(request);
    clubImages.replace(FilePurpose.CLUB_POST_IMAGE, postId, memberId, request.imageFileId());
    return clubService.getClubWithHidden(clubId);
  }

  public void deletePost(UUID clubId, UUID postId, UUID memberId) {
    ClubPost post = findPost(clubId, postId, memberId);
    // 쓴 운영진이 이미 탈퇴했으면 남기지 않는다
    boolean keep = post.getMemberId() != null;
    clubImages.delete(FilePurpose.CLUB_POST_IMAGE, postId, keep);
    if (keep) {
      post.delete();
    } else {
      postRepository.delete(post);
    }
  }

  /** 맡은 일을 받을 사람에게 넘기고 나는 운영진에서 빠진다. 부원이 아니면 동아리 채팅방에서도 나간다 */
  public void transfer(UUID clubId, UUID memberId, ClubTransferRequest request) {
    clubMemberRepository.lock(clubId);
    String role = clubAccess.requireManager(clubId, memberId);
    UUID receiverId = clubMemberRepository.findByCode(request.code().strip().toUpperCase(Locale.ROOT))
        .filter(id -> !id.equals(memberId))
        .orElseThrow(() -> new CustomException(ErrorCode.CLUB_TRANSFER_CODE_WRONG));
    if (clubMemberRepository.removeManager(clubId, memberId) == 0) {
      throw new CustomException(ErrorCode.CLUB_MANAGER_ONLY);
    }
    clubMemberRepository.addManager(clubId, receiverId, role);
    clubChatService.removeOutsider(clubId, memberId);
  }

  private ClubPost findPost(UUID clubId, UUID postId, UUID memberId) {
    clubAccess.requireManager(clubId, memberId);
    return postRepository.findByIdAndClubId(postId, clubId).orElseThrow(this::notFound);
  }

  private void requireClub(UUID clubId) {
    if (!clubRepository.existsById(clubId)) {
      throw notFound();
    }
  }

  private String newCode() {
    return random.ints(CODE_LENGTH, 0, CODE_LETTERS.length())
        .mapToObj(index -> String.valueOf(CODE_LETTERS.charAt(index))).collect(Collectors.joining());
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
