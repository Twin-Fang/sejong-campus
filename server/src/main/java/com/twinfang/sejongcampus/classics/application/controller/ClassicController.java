package com.twinfang.sejongcampus.classics.application.controller;

import com.twinfang.sejongcampus.classics.application.dto.request.ClassicReservationRequest;
import com.twinfang.sejongcampus.classics.application.service.ClassicService;
import com.twinfang.sejongcampus.classics.core.ClassicBook;
import com.twinfang.sejongcampus.classics.core.ClassicExam;
import com.twinfang.sejongcampus.classics.core.ClassicProgress;
import com.twinfang.sejongcampus.classics.core.ClassicReservation;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

// 고전독서 인증 현황과 검증시험 예약. 학교 접속은 강의실의 /api/me/classrooms/connection으로 함께 잇는다
@RestController
@RequestMapping("/api/me/classics")
@RequiredArgsConstructor
public class ClassicController {

  private final ClassicService classicService;

  @GetMapping
  public ClassicProgress getProgress(@AuthenticationPrincipal Jwt jwt) {
    return classicService.getProgress(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/books")
  public List<ClassicBook> getBooks(@AuthenticationPrincipal Jwt jwt) {
    return classicService.getBooks(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/exams")
  public List<ClassicExam> getExams(@AuthenticationPrincipal Jwt jwt) {
    return classicService.getExams(UUID.fromString(jwt.getSubject()));
  }

  @PostMapping("/reservations")
  public ClassicReservation reserve(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ClassicReservationRequest request) {
    return classicService.reserve(UUID.fromString(jwt.getSubject()), request.bookCode(), request.examId(), request.date());
  }

  @DeleteMapping("/reservations/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
    classicService.cancel(UUID.fromString(jwt.getSubject()), id);
  }
}
