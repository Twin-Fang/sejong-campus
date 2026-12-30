package com.twinfang.sejongcampus.search.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerFeedbackResponse;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerFeedbackSummaryResponse;
import com.twinfang.sejongcampus.search.application.service.AnswerFeedbackService;
import com.twinfang.sejongcampus.search.core.AnswerRating;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/answer-feedbacks")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.ANSWER_FEEDBACK)
public class AdminAnswerFeedbackController {

  private final AnswerFeedbackService answerFeedbackService;

  @GetMapping
  public PagedModel<AnswerFeedbackResponse> getFeedbacks(
      @RequestParam(defaultValue = "DISLIKE") AnswerRating rating,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(answerFeedbackService.getFeedbacks(rating, page, size));
  }

  @GetMapping("/summary")
  public AnswerFeedbackSummaryResponse getSummary() {
    return answerFeedbackService.getSummary();
  }
}
