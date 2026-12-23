package com.twinfang.sejongcampus.member.infrastructure.repository;

import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface MemberRepository extends JpaRepository<Member, UUID> {

  Optional<Member> findByStudentId(String studentId);

  Optional<Member> findByStudentIdAndConsentedAtIsNotNull(String studentId);

  List<Member> findByCompetencyTotalIsNotNull();

  List<Member> findTop20ByStudentIdStartingWithOrNameStartingWithOrderByStudentId(String studentId, String name);

  long countByConsentedAtIsNotNull();

  @Query("select m.questionResetAt from Member m where m.id = :memberId")
  Optional<Instant> findQuestionResetAt(UUID memberId);

  @Query("select m.consentedAt from Member m where m.consentedAt >= :since")
  List<Instant> findConsentedAtSince(Instant since);
}
