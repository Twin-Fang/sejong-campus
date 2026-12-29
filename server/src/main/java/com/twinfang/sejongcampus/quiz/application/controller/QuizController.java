package com.twinfang.sejongcampus.quiz.application.controller;

import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRequest;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResultResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResultSummaryResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizSummaryResponse;
import com.twinfang.sejongcampus.quiz.application.service.QuizService;
import com.twinfang.sejongcampus.quiz.application.service.QuizViewService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 내가 만든 퀴즈와 내가 함께한 지난 결과 */
@RestController
@RequestMapping("/api/quizzes")
@RequiredArgsConstructor
public class QuizController {

  private final QuizService quizService;
  private final QuizViewService viewService;
  private final FileDownload fileDownload;

  @GetMapping
  public List<QuizSummaryResponse> getQuizzes(@AuthenticationPrincipal Jwt jwt) {
    return quizService.getQuizzes(memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public QuizResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody QuizRequest request) {
    return quizService.create(memberId(jwt), request);
  }

  @GetMapping("/{id}")
  public QuizResponse getQuiz(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return quizService.getQuiz(memberId(jwt), id);
  }

  @PutMapping("/{id}")
  public QuizResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizRequest request) {
    return quizService.update(memberId(jwt), id, request);
  }

  @PostMapping("/{id}/complete")
  public QuizResponse complete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return quizService.complete(memberId(jwt), id);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    quizService.delete(memberId(jwt), id);
  }

  @GetMapping("/results")
  public List<QuizResultSummaryResponse> getResults(@AuthenticationPrincipal Jwt jwt) {
    return viewService.getResults(memberId(jwt));
  }

  @GetMapping("/results/{roomId}/{round}")
  public QuizResultResponse getResult(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable int round) {
    return viewService.getResult(roomId, round, memberId(jwt));
  }

  @GetMapping("/results/{roomId}/{round}/questions/{number}/image")
  public ResponseEntity<Resource> getResultImage(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable int round, @PathVariable int number) {
    return fileDownload.respondRechecked(viewService.getResultImage(roomId, round, number, memberId(jwt)));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
