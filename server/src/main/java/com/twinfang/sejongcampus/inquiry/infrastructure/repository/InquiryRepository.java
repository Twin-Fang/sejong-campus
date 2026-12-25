package com.twinfang.sejongcampus.inquiry.infrastructure.repository;

import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryCountResponse;
import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import com.twinfang.sejongcampus.inquiry.infrastructure.entity.Inquiry;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

public interface InquiryRepository extends JpaRepository<Inquiry, UUID> {

  Page<Inquiry> findByMemberIdOrderByCreatedAtDescId(UUID memberId, Pageable pageable);

  Optional<Inquiry> findByIdAndMemberId(UUID id, UUID memberId);

  // 두 관리자가 함께 눌러도 차례로 확인해 뒤의 것이 바뀐 버전을 보게 한다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  Optional<Inquiry> findForUpdateById(UUID id);

  long countByMemberIdAndCreatedAtGreaterThanEqual(UUID memberId, Instant since);

  List<Inquiry> findByMemberIdAndTypeAndContentAndCreatedAtAfter(UUID memberId, InquiryType type, String content, Instant after);

  long countByStatusNot(InquiryStatus status);

  @Query("""
      SELECT inquiry FROM Inquiry inquiry WHERE inquiry.status = :status AND (:type IS NULL OR inquiry.type = :type)
      ORDER BY inquiry.createdAt DESC, inquiry.id""")
  Page<Inquiry> findForAdmin(InquiryType type, InquiryStatus status, Pageable pageable);

  @Query("""
      SELECT new com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryCountResponse(inquiry.type, inquiry.status, count(*))
      FROM Inquiry inquiry WHERE inquiry.status <> InquiryStatus.DONE GROUP BY inquiry.type, inquiry.status""")
  List<InquiryCountResponse> countPending();

  // 같은 학생이 빠르게 두 번 보내도 한 번씩 차례로 확인하게 한다. 트랜잭션이 끝나면 풀린다
  @Query(value = "SELECT 1 FROM member WHERE id = :memberId FOR NO KEY UPDATE", nativeQuery = true)
  Optional<Integer> lockMember(UUID memberId);
}
