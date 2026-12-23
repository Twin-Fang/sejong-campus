package com.twinfang.sejongcampus.search.infrastructure.repository;

import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface QuestionHistoryRepository extends JpaRepository<QuestionHistory, UUID> {

  List<QuestionHistory> findTop30ByMemberIdOrderByCreatedAtDesc(UUID memberId);
}
