package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.AdminClubResponse.DeletedPost;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPostResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubSummaryResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubSummaryResponse.Recruit;
import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.Club;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class ClubService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 지금 모집하는 글을 먼저, 그 안에서는 마감이 가까운 글을 먼저 고른다
  private static final Comparator<Recruit> NEAREST = Comparator.comparing((Recruit recruit) -> recruit.status() != RecruitStatus.OPEN)
      .thenComparing(Recruit::endsOn, Comparator.nullsLast(Comparator.naturalOrder()))
      .thenComparing(Recruit::startsOn);

  private final ClubRepository clubRepository;
  private final ClubPostRepository postRepository;
  private final ClubImages clubImages;

  public List<ClubSummaryResponse> getClubs() {
    LocalDate today = LocalDate.now(SEOUL);
    // DB의 정렬 규칙은 한글을 가나다순으로 두지 않을 수 있어 여기서 정렬한다
    List<Club> clubs = clubRepository.findAll().stream().sorted(Comparator.comparing(Club::getName)).toList();
    Map<UUID, FileResponse> logos = clubImages.find(FilePurpose.CLUB_LOGO, clubs.stream().map(Club::getId).toList());
    Map<UUID, List<ClubPost>> recruits = postRepository.findByTypeAndHiddenAtIsNull(ClubPostType.RECRUIT).stream()
        .collect(Collectors.groupingBy(ClubPost::getClubId));
    return clubs.stream().map(club -> ClubSummaryResponse.of(club, logos.get(club.getId()),
        pickRecruit(recruits.getOrDefault(club.getId(), List.of()), today))).toList();
  }

  public ClubResponse getClub(UUID id) {
    return getClub(id, false);
  }

  /** 숨긴 글까지 담은 동아리. 운영진과 관리자에게만 보여 준다 */
  public ClubResponse getClubWithHidden(UUID id) {
    return getClub(id, true);
  }

  /** 지운 글. 운영진에게도 보이지 않고 관리자에게만 보여 준다 */
  public List<DeletedPost> getDeletedPosts(UUID id) {
    LocalDate today = LocalDate.now(SEOUL);
    List<ClubPost> posts = postRepository.findDeleted(id);
    Map<UUID, FileResponse> images = clubImages.findKept(posts.stream().map(ClubPost::getId).toList());
    return posts.stream()
        .map(post -> new DeletedPost(ClubPostResponse.of(post, images.get(post.getId()), today), post.getDeletedAt())).toList();
  }

  private ClubResponse getClub(UUID id, boolean withHidden) {
    Club club = clubRepository.findById(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    LocalDate today = LocalDate.now(SEOUL);
    List<ClubPost> posts = postRepository.findByClubIdOrderByCreatedAtDescId(id).stream()
        .filter(post -> withHidden || post.getHiddenAt() == null).toList();
    Map<UUID, FileResponse> images = clubImages.find(FilePurpose.CLUB_POST_IMAGE, posts.stream().map(ClubPost::getId).toList());
    return ClubResponse.of(club, clubImages.find(FilePurpose.CLUB_LOGO, List.of(id)).get(id),
        posts.stream().map(post -> ClubPostResponse.of(post, images.get(post.getId()), today)).toList());
  }

  private Recruit pickRecruit(List<ClubPost> posts, LocalDate today) {
    return posts.stream()
        .map(post -> new Recruit(RecruitStatus.of(post.getStartsOn(), post.getEndsOn(), today), post.getStartsOn(), post.getEndsOn()))
        .filter(recruit -> recruit.status() != RecruitStatus.CLOSED)
        .min(NEAREST).orElse(null);
  }
}
