package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitInterview;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ClubRecruitInterviewRepository extends JpaRepository<ClubRecruitInterview, UUID> {

  List<ClubRecruitInterview> findByAnswerUntilGreaterThanEqualAndAnswerUntilLessThan(Instant from, Instant to);
}
