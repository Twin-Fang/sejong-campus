package com.twinfang.sejongcampus.member.infrastructure.repository;

import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MemberRepository extends JpaRepository<Member, UUID> {

  Optional<Member> findByStudentId(String studentId);

  Optional<Member> findByStudentIdAndConsentedAtIsNotNull(String studentId);

  List<Member> findByCompetencyTotalIsNotNull();
}
