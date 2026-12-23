package com.twinfang.sejongcampus.recommend.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.recommend.infrastructure.entity.ExternalRecommendation;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.transaction.annotation.Transactional;

public interface ExternalRecommendationRepository extends JpaRepository<ExternalRecommendation, UUID> {

  // 두 학생이 동시에 처음 열면 같은 날 추천이 두 개 생길 수 있어 먼저 만든 것을 쓴다
  Optional<ExternalRecommendation> findFirstByCategoryAndMajorAndCareerGoalAndRecommendedOnOrderByCreatedAt(
      Interest category, String major, String careerGoal, LocalDate recommendedOn);

  @Transactional
  @Modifying
  @Query("delete from ExternalRecommendation r where r.recommendedOn < :day")
  void deleteBefore(LocalDate day);
}
