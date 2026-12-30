package com.twinfang.sejongcampus.quiz.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizCloseRequest;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizDetailResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizRoomDetailResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizRoomResponse;
import com.twinfang.sejongcampus.quiz.application.service.AdminQuizService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/quizzes")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.QUIZ)
public class AdminQuizController {

  private final AdminQuizService quizService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping
  public List<AdminQuizResponse> getQuizzes(@RequestParam(defaultValue = "false") boolean reportedOnly,
      @RequestParam(defaultValue = "false") boolean hiddenOnly, @RequestParam(defaultValue = "") String keyword) {
    return quizService.getQuizzes(reportedOnly, hiddenOnly, keyword);
  }

  @GetMapping("/{id}")
  public AdminQuizDetailResponse getQuiz(@PathVariable UUID id) {
    return quizService.getQuiz(id);
  }

  @GetMapping("/{id}/questions/{number}/image")
  public ResponseEntity<Resource> getQuizImage(@PathVariable UUID id, @PathVariable int number) {
    return fileDownload.respondRechecked(quizService.getQuizImage(id, number));
  }

  @PostMapping("/{id}/hide")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void hide(@PathVariable UUID id, @Valid @RequestBody QuizCloseRequest request, @AuthenticationPrincipal Jwt jwt) {
    quizService.hide(id, request.reason(), admin(jwt));
  }

  @PostMapping("/{id}/restore")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void restore(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    quizService.restore(id, admin(jwt));
  }

  /** 신고를 문제없음으로 끝낸다 */
  @PutMapping("/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void dismissQuizReports(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    quizService.dismissQuizReports(id, admin(jwt));
  }

  @GetMapping("/rooms")
  public List<AdminQuizRoomResponse> getRooms(@RequestParam(defaultValue = "false") boolean reportedOnly) {
    return quizService.getRooms(reportedOnly);
  }

  @GetMapping("/rooms/{id}")
  public AdminQuizRoomDetailResponse getRoom(@PathVariable UUID id) {
    return quizService.getRoom(id);
  }

  @GetMapping("/rooms/{id}/questions/{number}/image")
  public ResponseEntity<Resource> getRoomImage(@PathVariable UUID id, @PathVariable int number) {
    return fileDownload.respondRechecked(quizService.getRoomImage(id, number));
  }

  @PostMapping("/rooms/{id}/close")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void closeRoom(@PathVariable UUID id, @Valid @RequestBody QuizCloseRequest request, @AuthenticationPrincipal Jwt jwt) {
    quizService.closeRoom(id, request.reason(), admin(jwt));
  }

  /** 신고를 문제없음으로 끝낸다 */
  @PutMapping("/rooms/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void dismissRoomReports(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    quizService.dismissRoomReports(id, admin(jwt));
  }

  @GetMapping("/actions")
  public List<AdminActionResponse> getActions() {
    return quizService.getActions();
  }

  private String admin(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
