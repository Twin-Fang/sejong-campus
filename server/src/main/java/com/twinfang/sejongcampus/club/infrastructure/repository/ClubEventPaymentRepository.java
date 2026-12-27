package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventPayment;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface ClubEventPaymentRepository extends JpaRepository<ClubEventPayment, UUID> {

  Optional<ClubEventPayment> findByEventIdAndMemberId(UUID eventId, UUID memberId);

  List<ClubEventPayment> findByEventIdInAndMemberId(Collection<UUID> eventIds, UUID memberId);

  List<ClubEventPayment> findByEventIdOrderByNameAscId(UUID eventId);

  long countByEventIdAndStatus(UUID eventId, ClubPaymentStatus status);

  boolean existsByEventId(UUID eventId);

  // 회원을 지운 뒤에 부른다. 이름, 금액, 상태, 확인한 때만 남긴다
  @Modifying
  @Query("UPDATE ClubEventPayment payment SET payment.reason = NULL WHERE payment.memberId IS NULL AND payment.reason IS NOT NULL")
  void clearWithdrawn();
}
