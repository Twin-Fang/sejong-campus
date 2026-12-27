package com.twinfang.sejongcampus.exam.application.controller;

import com.twinfang.sejongcampus.exam.application.dto.request.TakedownRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.TakedownTargetResponse;
import com.twinfang.sejongcampus.exam.application.service.ExamService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

// 저작권자는 학교 계정이 없을 수 있어 로그인하지 않아도 쓸 수 있다
@RestController
@RequestMapping("/api/exam-takedowns")
@RequiredArgsConstructor
public class TakedownController {

  private final ExamService examService;

  @GetMapping("/materials")
  public List<TakedownTargetResponse> findTargets(@RequestParam @Size(max = 100) String query) {
    return examService.findTakedownTargets(query);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void request(@Valid @RequestBody TakedownRequest request, HttpServletRequest httpRequest) {
    examService.requestTakedown(request, httpRequest.getRemoteAddr());
  }
}
