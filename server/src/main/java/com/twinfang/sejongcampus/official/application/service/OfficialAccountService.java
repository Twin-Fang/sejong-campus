package com.twinfang.sejongcampus.official.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubImages;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedPostRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository.StoryRow;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.official.application.dto.request.OfficialUpdateRequest;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialProfileResponse;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialSummaryResponse;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.core.OfficialRole;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository.ManagedAccount;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialFollowRepository;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialReportRepository;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 보는 공식 계정과 팔로우 */
@Service
@RequiredArgsConstructor
@Transactional
public class OfficialAccountService {

  private final OfficialAccountRepository accountRepository;
  private final OfficialFollowRepository followRepository;
  private final OfficialReportRepository reportRepository;
  private final FeedPostRepository postRepository;
  private final StoryRepository storyRepository;
  private final OfficialAccess access;
  private final ClubImages clubImages;

  /** 내가 맡은 계정을 이름 순서로 준다 */
  @Transactional(readOnly = true)
  public List<OfficialSummaryResponse> getManaged(UUID memberId) {
    Map<UUID, OfficialRole> roles = accountRepository.findManaged(memberId).stream().collect(Collectors.toMap(ManagedAccount::id, ManagedAccount::role));
    if (roles.isEmpty()) {
      return List.of();
    }
    Map<UUID, FileResponse> logos = clubImages.find(FilePurpose.CLUB_LOGO, List.copyOf(roles.keySet()));
    return accountRepository.findAll().stream()
        .filter(it -> roles.containsKey(it.id()))
        .sorted(Comparator.comparing(OfficialAccount::name))
        .map(it -> new OfficialSummaryResponse(it.id(), it.type(), it.name(), urlOf(logos.get(it.id())), roles.get(it.id()).getLabel(), it.open(), it.deletedAt() != null))
        .toList();
  }

  /** 멈췄거나 차단한 계정과 없는 계정을 구분해 알리지 않는다. 맡은 학생에게는 멈춘 계정과 지운 계정도 나눠서 준다 */
  @Transactional(readOnly = true)
  public OfficialProfileResponse getProfile(UUID id, UUID viewerId) {
    OfficialAccount account = accountRepository.find(id).orElseThrow(this::notFound);
    OfficialRole role = accountRepository.findRole(id, viewerId).orElse(null);
    if (role == null) {
      requireVisible(id, viewerId);
    }
    Optional<Boolean> notified = followRepository.findNotified(id, viewerId);
    List<StoryRow> stories = storyRepository.find(viewerId, id);
    return new OfficialProfileResponse(id, account.type(), account.kind().getLabel(), account.name(), account.introduction(),
        urlOf(clubImages.find(FilePurpose.CLUB_LOGO, List.of(id)).get(id)), followRepository.count(id), postRepository.count(id, viewerId),
        notified.isPresent(), notified.orElse(false), role == null ? null : role.getLabel(), role == OfficialRole.LEADER, account.open(),
        account.deletedAt() != null, account.stopReason(), !stories.isEmpty(), stories.stream().allMatch(row -> row.story().seen()));
  }

  /** 이름은 관리자만 바꾼다. 동아리의 소개와 로고는 동아리 화면에서 바꾼다 */
  public void update(UUID id, UUID memberId, OfficialUpdateRequest request) {
    OfficialAccount account = access.requireWritable(id, memberId);
    if (account.kind() == OfficialKind.CLUB) {
      throw new CustomException(ErrorCode.OFFICIAL_CLUB_ONLY);
    }
    accountRepository.introduce(account, request.introduction().strip());
    if (request.logoFileId() != null) {
      clubImages.replace(FilePurpose.CLUB_LOGO, id, memberId, request.logoFileId());
    }
  }

  public void follow(UUID id, UUID memberId) {
    requireVisible(id, memberId);
    followRepository.follow(id, memberId);
  }

  public void unfollow(UUID id, UUID memberId) {
    followRepository.unfollow(id, memberId);
  }

  public void changeNotified(UUID id, UUID memberId, boolean notified) {
    if (!followRepository.changeNotified(id, memberId, notified)) {
      throw notFound();
    }
  }

  public void report(UUID id, UUID memberId, ReportRequest request) {
    requireOthers(id, memberId);
    reportRepository.create(id, memberId, request.reason(), request.detail() == null ? "" : request.detail().strip());
  }

  /** 단체만 차단한다. 글을 올린 학생은 알 수 없으므로 차단하지 않는다 */
  public void block(UUID id, UUID memberId) {
    requireOthers(id, memberId);
    followRepository.block(id, memberId);
    followRepository.unfollow(id, memberId);
  }

  private void requireOthers(UUID id, UUID memberId) {
    requireVisible(id, memberId);
    if (accountRepository.findRole(id, memberId).isPresent()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
  }

  private void requireVisible(UUID id, UUID viewerId) {
    if (!accountRepository.isVisible(id, viewerId)) {
      throw notFound();
    }
  }

  private String urlOf(FileResponse logo) {
    return logo == null ? null : logo.url();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
