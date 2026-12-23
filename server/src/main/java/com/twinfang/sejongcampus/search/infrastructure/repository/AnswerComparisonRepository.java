package com.twinfang.sejongcampus.search.infrastructure.repository;

import com.twinfang.sejongcampus.search.core.AnswerVersion;
import com.twinfang.sejongcampus.search.infrastructure.entity.AnswerComparison;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AnswerComparisonRepository extends JpaRepository<AnswerComparison, UUID> {

  Optional<AnswerComparison> findByQuestionHistoryId(UUID questionHistoryId);

  int countByCreatedAtGreaterThanEqual(Instant from);

  long countByCurrentPromptAndCandidatePromptAndChosen(String currentPrompt, String candidatePrompt, AnswerVersion chosen);
}
