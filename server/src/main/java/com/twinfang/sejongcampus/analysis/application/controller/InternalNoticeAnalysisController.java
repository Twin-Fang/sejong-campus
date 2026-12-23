package com.twinfang.sejongcampus.analysis.application.controller;

import com.twinfang.sejongcampus.analysis.application.dto.request.AnalysisSaveRequest;
import com.twinfang.sejongcampus.analysis.application.dto.response.AnalysisTargetResponse;
import com.twinfang.sejongcampus.analysis.application.service.NoticeAnalysisService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/internal/notice-analyses")
@RequiredArgsConstructor
public class InternalNoticeAnalysisController {

  private final NoticeAnalysisService noticeAnalysisService;

  @GetMapping("/targets")
  public List<AnalysisTargetResponse> getTargets() {
    return noticeAnalysisService.getTargets();
  }

  @PutMapping("/{noticeId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@PathVariable UUID noticeId, @RequestBody @Valid AnalysisSaveRequest request) {
    noticeAnalysisService.save(noticeId, request);
  }
}
