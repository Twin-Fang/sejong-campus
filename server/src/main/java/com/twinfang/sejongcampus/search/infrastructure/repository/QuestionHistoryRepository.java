package com.twinfang.sejongcampus.search.infrastructure.repository;

import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface QuestionHistoryRepository extends JpaRepository<QuestionHistory, UUID> {

  int countByMemberIdAndCreatedAtGreaterThanEqual(UUID memberId, Instant from);

  Page<QuestionHistory> findByMemberId(UUID memberId, Pageable pageable);

  List<QuestionHistory> findTop30ByMemberIdOrderByCreatedAtDesc(UUID memberId);
}
