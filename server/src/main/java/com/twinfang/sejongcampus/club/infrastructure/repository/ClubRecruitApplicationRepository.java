package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface ClubRecruitApplicationRepository extends JpaRepository<ClubRecruitApplication, UUID> {

  Optional<ClubRecruitApplication> findByPostIdAndMemberId(UUID postId, UUID memberId);

  Optional<ClubRecruitApplication> findByIdAndPostId(UUID id, UUID postId);

  List<ClubRecruitApplication> findByPostIdOrderByCreatedAtAscId(UUID postId);

  List<ClubRecruitApplication> findByMemberIdOrderByCreatedAtDescId(UUID memberId);

  boolean existsByPostId(UUID postId);

  boolean existsByPostIdAndResultSentAtIsNullAndWithdrawnAtIsNull(UUID postId);

  boolean existsByPostIdAndResultSentAtIsNotNull(UUID postId);

  boolean existsByPostIdAndDocumentPassedAtIsNotNull(UUID postId);

  /** 알린 면접이 이 사이에 있고 아직 결과를 기다리는 지원서 */
  List<ClubRecruitApplication> findByInterviewAtGreaterThanEqualAndInterviewAtLessThanAndInterviewSentAtIsNotNullAndResultSentAtIsNull(Instant from, Instant to);

  /** 합격해서 부원이 됐다가 빠진 학생의 지원서를 지운다 */
  @Modifying
  @Query(value = """
      DELETE FROM club_recruit_application a USING club_post p
      WHERE p.id = a.post_id AND p.club_id = :clubId AND a.member_id = :memberId AND a.decision = 'ACCEPTED' AND a.result_sent_at IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM club_person o WHERE o.club_id = :clubId AND o.member_id = :memberId)""", nativeQuery = true)
  void deleteOutsider(UUID clubId, UUID memberId);

  /** 결과를 보낸 지 days일이 지난 불합격 지원서와, 마감하고 days일이 지나도록 결과를 보내지 않은 지원서. 마감이 없으면 낸 날부터 센다 */
  @Modifying
  @Query(value = """
      DELETE FROM club_recruit_application a USING club_post p
      WHERE p.id = a.post_id AND (
        (a.decision = 'REJECTED' AND a.result_sent_at < now() - make_interval(days => :days))
        OR (a.result_sent_at IS NULL AND COALESCE((p.ends_on + COALESCE(p.ends_time, TIME '24:00')) AT TIME ZONE 'Asia/Seoul', a.submitted_at)
          < now() - make_interval(days => :days)))""", nativeQuery = true)
  int deleteExpired(int days);
}
