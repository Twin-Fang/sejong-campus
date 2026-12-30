package com.twinfang.sejongcampus.member.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventPaymentRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityCommentRepository;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.emoticon.application.service.EmoticonApplicationService;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedCommentRepository;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import com.twinfang.sejongcampus.file.infrastructure.repository.StoredFileRepository;
import com.twinfang.sejongcampus.member.application.dto.request.ProfileRequest;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.member.core.HomeLayout;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.ProfileReportRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationSettingRepository;
import com.twinfang.sejongcampus.showcase.infrastructure.repository.ShowcaseRepository;
import com.twinfang.sejongcampus.studentnews.application.service.StudentNewsCleaner;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class MemberService {

  private final MemberRepository memberRepository;
  private final NotificationSettingRepository notificationSettingRepository;
  private final ProfileReportRepository profileReportRepository;
  private final CommunityCommentRepository communityCommentRepository;
  private final FeedCommentRepository feedCommentRepository;
  private final ClubPostRepository clubPostRepository;
  private final ClubEventPaymentRepository clubEventPaymentRepository;
  private final ShowcaseRepository showcaseRepository;
  private final EmoticonApplicationService emoticonApplicationService;
  private final StudentNewsCleaner studentNewsCleaner;
  private final FileService fileService;
  private final StoredFileRepository storedFileRepository;
  private final FileProperties fileProperties;
  private final CreditService creditService;

  // 동의한 회원이면 포털에서 받은 값을 새로 고치고 돌려준다
  @Transactional
  public Optional<Member> refreshConsented(PortalProfile profile) {
    return memberRepository.findByStudentIdAndConsentedAtIsNotNull(profile.studentId())
        .map(member -> {
          member.updatePortalProfile(profile);
          return member;
        });
  }

  @Transactional
  public Member signup(PortalProfile portalProfile, List<Interest> interests, String careerGoal, ProfileRequest profile) {
    Member member = memberRepository.findByStudentId(portalProfile.studentId())
        .orElseGet(() -> new Member(portalProfile.studentId()));
    member.updatePortalProfile(portalProfile);
    member.consent(interests, careerGoal);
    member.consentCompetency();
    if (profile != null) {
      member.updateProfile(profile);
    }
    return memberRepository.save(member);
  }

  // 토큰은 유효하지만 회원이 없으면 다시 로그인해야 하므로 401로 응답한다
  @Transactional(readOnly = true)
  public Member getMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
  }

  @Transactional
  public Member updateProfile(UUID memberId, ProfileRequest profile) {
    Member member = getMember(memberId);
    member.updateProfile(profile);
    return member;
  }

  @Transactional
  public Member updateAvatar(UUID memberId, Avatar avatar) {
    Member member = getMember(memberId);
    member.changeAvatar(avatar);
    return member;
  }

  /** photoId가 null이면 사진을 지운다 */
  @Transactional
  public Member updatePhoto(UUID memberId, UUID photoId) {
    Member member = getMember(memberId);
    fileService.replace(FilePurpose.PROFILE_PHOTO, memberId, memberId, photoId == null ? List.of() : List.of(photoId));
    member.changePhotoUrl(photoId == null ? null : "/api/profile-photos/" + photoId);
    profileReportRepository.reopenIfHidden(memberId);
    return member;
  }

  @Transactional
  public Member updateIntroduction(UUID memberId, Introduction introduction) {
    Member member = getMember(memberId);
    member.updateIntroduction(introduction);
    profileReportRepository.reopenIfHidden(memberId);
    return member;
  }

  @Transactional
  public Member updateHomeLayout(UUID memberId, HomeLayout homeLayout) {
    Member member = getMember(memberId);
    member.updateHomeLayout(homeLayout);
    return member;
  }

  @Transactional
  public Member updateSearchable(UUID memberId, boolean searchable) {
    Member member = getMember(memberId);
    member.changeSearchable(searchable);
    return member;
  }

  // 비공개이거나 관리자가 가린 회원과 없는 회원을 구분해 알리지 않는다
  @Transactional(readOnly = true)
  public Member getPublishedMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .filter(member -> member.getIntroduction() != null && member.getIntroduction().published() && !member.isProfileHidden())
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  @Transactional
  public Member addInterest(UUID memberId, Interest interest) {
    Member member = getMember(memberId);
    if (!member.getInterests().contains(interest)) {
      member.addInterest(interest);
      notificationSettingRepository.addInterest(memberId, interest.name());
    }
    return member;
  }

  // 추천과 새 공지 알림이 관심 분야를 따르므로 하나는 남긴다
  @Transactional
  public Member removeInterest(UUID memberId, Interest interest) {
    Member member = getMember(memberId);
    if (member.getInterests().contains(interest)) {
      if (member.getInterests().size() == 1) {
        throw new CustomException(ErrorCode.LAST_INTEREST);
      }
      member.removeInterest(interest);
      notificationSettingRepository.removeInterest(memberId, interest.name());
    }
    return member;
  }

  @Transactional
  public void consentCommunity(UUID memberId) {
    getMember(memberId).consentCommunity();
  }

  @Transactional
  public void withdraw(UUID memberId) {
    memberRepository.findById(memberId).ifPresent(creditService::recordJoined);
    emoticonApplicationService.leave(memberId);
    studentNewsCleaner.deletePersonal(memberId);
    memberRepository.deleteById(memberId);
    memberRepository.flush();
    communityCommentRepository.clearWithdrawn();
    feedCommentRepository.clearWithdrawn();
    storedFileRepository.deleteWithdrawn(FilePurpose.PROFILE_PHOTO);
    storedFileRepository.deleteWithdrawn(FilePurpose.COMMUNITY_ATTACHMENT);
    storedFileRepository.deleteWithdrawn(FilePurpose.MARKET_IMAGE);
    storedFileRepository.deleteWithdrawn(FilePurpose.FEED_IMAGE);
    storedFileRepository.deleteWithdrawn(FilePurpose.STORY_IMAGE);
    storedFileRepository.deleteWithdrawn(FilePurpose.INQUIRY_IMAGE);
    storedFileRepository.deleteWithdrawn(FilePurpose.SHOP_REVIEW_IMAGE);
    storedFileRepository.deleteWithdrawn(FilePurpose.QUIZ_IMAGE);
    storedFileRepository.deleteWithdrawn(FilePurpose.CLUB_EVENT_RECEIPT);
    storedFileRepository.deleteWithdrawn(FilePurpose.CLUB_EVENT_PHOTO);
    clubEventPaymentRepository.clearWithdrawn();
    // 탈퇴 전에 지워서 관리자만 보던 것도 남기지 않는다
    clubPostRepository.purgeWithdrawn();
    showcaseRepository.purgeWithdrawn();
    storedFileRepository.releaseWithdrawn();
    deleteOldPhoto(memberId);
  }

  // 예전 방식으로 저장한 사진은 더는 보이지 않지만 파일이 남아 있어서 탈퇴할 때 지운다
  private void deleteOldPhoto(UUID memberId) {
    try {
      Files.deleteIfExists(fileProperties.rootDir().resolve("private/profile/" + memberId + ".webp"));
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }
}
