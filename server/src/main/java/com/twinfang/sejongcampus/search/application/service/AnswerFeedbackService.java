package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerFeedbackResponse;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerFeedbackSummaryResponse;
import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import com.twinfang.sejongcampus.search.core.AnswerRating;
import com.twinfang.sejongcampus.search.core.AnswerVersion;
import com.twinfang.sejongcampus.search.infrastructure.entity.AnswerComparison;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerComparisonRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerFeedbackRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerFeedbackRepository.AnswerFeedback;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerFeedbackRepository.FeedbackCount;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AnswerFeedbackService {

  private final AnswerFeedbackRepository answerFeedbackRepository;
  private final AnswerComparisonRepository answerComparisonRepository;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final MemberRepository memberRepository;
  private final SettingService settingService;

  public void rate(UUID memberId, UUID questionHistoryId, AnswerRating rating, AnswerFeedbackReason reason) {
    findOwn(memberId, questionHistoryId);
    answerFeedbackRepository.save(questionHistoryId, rating, rating == AnswerRating.DISLIKE ? reason : null);
  }

  public void cancel(UUID memberId, UUID questionHistoryId) {
    findOwn(memberId, questionHistoryId);
    answerFeedbackRepository.delete(questionHistoryId);
  }

  // 고른 답변을 질문 기록에 남겨 다시 들어와도 그 답변이 보이게 한다
  public void choose(UUID memberId, UUID questionHistoryId, AnswerVersion version) {
    QuestionHistory history = findOwn(memberId, questionHistoryId);
    AnswerComparison comparison = answerComparisonRepository.findByQuestionHistoryId(questionHistoryId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    comparison.choose(version);
    history.changeResponse(comparison.getChosenResponse());
  }

  @Transactional(readOnly = true)
  public AnswerFeedbackSummaryResponse getSummary() {
    List<FeedbackCount> counts = answerFeedbackRepository.count();
    String current = settingService.getText(SettingDefinition.CHAT_SYSTEM_PROMPT);
    String candidate = settingService.getText(SettingDefinition.CHAT_CANDIDATE_PROMPT);
    return new AnswerFeedbackSummaryResponse(sum(counts, AnswerRating.LIKE), sum(counts, AnswerRating.DISLIKE),
        counts.stream().filter(count -> count.reason() != null)
            .collect(Collectors.toMap(FeedbackCount::reason, FeedbackCount::count)),
        settingService.findCandidatePrompt(current).isPresent(),
        answerComparisonRepository.countByCurrentPromptAndCandidatePromptAndChosen(current, candidate, AnswerVersion.CURRENT),
        answerComparisonRepository.countByCurrentPromptAndCandidatePromptAndChosen(current, candidate, AnswerVersion.CANDIDATE));
  }

  @Transactional(readOnly = true)
  public Page<AnswerFeedbackResponse> getFeedbacks(AnswerRating rating, int page, int size) {
    Page<AnswerFeedback> feedbacks = answerFeedbackRepository.find(rating, PageRequest.of(page, size));
    Map<UUID, QuestionHistory> histories = questionHistoryRepository.findAllById(
            feedbacks.stream().map(AnswerFeedback::questionHistoryId).toList()).stream()
        .collect(Collectors.toMap(QuestionHistory::getId, Function.identity()));
    Map<UUID, Member> members = memberRepository.findAllById(
            histories.values().stream().map(QuestionHistory::getMemberId).distinct().toList()).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
    return feedbacks.map(feedback -> {
      QuestionHistory history = histories.get(feedback.questionHistoryId());
      return new AnswerFeedbackResponse(AdminQuestionResponse.of(history, members.get(history.getMemberId())),
          feedback.rating(), feedback.reason(), feedback.ratedAt());
    });
  }

  private long sum(List<FeedbackCount> counts, AnswerRating rating) {
    return counts.stream().filter(count -> count.rating() == rating).mapToLong(FeedbackCount::count).sum();
  }

  // 다른 학생의 답변이면 있는지도 알 수 없게 없는 답변과 똑같이 답한다
  private QuestionHistory findOwn(UUID memberId, UUID questionHistoryId) {
    return questionHistoryRepository.findById(questionHistoryId)
        .filter(history -> history.getMemberId().equals(memberId))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
