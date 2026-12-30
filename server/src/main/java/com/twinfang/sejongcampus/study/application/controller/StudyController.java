package com.twinfang.sejongcampus.study.application.controller;

import com.twinfang.sejongcampus.study.application.dto.request.StudyLeaveRequest;
import com.twinfang.sejongcampus.study.application.dto.request.StudyReturnRequest;
import com.twinfang.sejongcampus.study.application.dto.response.StudyGroupRankingResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRankingResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRecordsResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudySessionResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudyStatusResponse;
import com.twinfang.sejongcampus.study.application.service.StudyService;
import com.twinfang.sejongcampus.study.core.StudyGroupBy;
import com.twinfang.sejongcampus.study.core.StudyPeriod;
import com.twinfang.sejongcampus.study.core.StudyRankingScope;
import jakarta.validation.Valid;
import java.time.YearMonth;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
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
@RequestMapping("/api/me/study")
@RequiredArgsConstructor
public class StudyController {

  private final StudyService studyService;

  @GetMapping
  public StudyStatusResponse getStatus(@AuthenticationPrincipal Jwt jwt) {
    return studyService.getStatus(memberId(jwt));
  }

  @PostMapping("/sessions")
  public StudyStatusResponse start(@AuthenticationPrincipal Jwt jwt) {
    return studyService.start(memberId(jwt));
  }

  /** 아직 공부 중이라고 답해 한도를 다시 3시간으로 늘린다 */
  @PostMapping("/sessions/{id}/continue")
  public StudyStatusResponse confirm(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    return studyService.confirm(memberId(jwt), id);
  }

  @PostMapping("/sessions/{id}/leave")
  public StudyStatusResponse leave(@PathVariable UUID id, @Valid @RequestBody StudyLeaveRequest request, @AuthenticationPrincipal Jwt jwt) {
    return studyService.leave(memberId(jwt), id, request);
  }

  @PostMapping("/sessions/{id}/return")
  public StudyStatusResponse comeBack(@PathVariable UUID id, @Valid @RequestBody StudyReturnRequest request, @AuthenticationPrincipal Jwt jwt) {
    return studyService.comeBack(memberId(jwt), id, request);
  }

  @PostMapping("/sessions/{id}/stop")
  public StudySessionResponse stop(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    return studyService.stop(memberId(jwt), id);
  }

  @GetMapping("/records")
  public StudyRecordsResponse getRecords(@RequestParam(required = false) YearMonth month, @AuthenticationPrincipal Jwt jwt) {
    return studyService.getRecords(memberId(jwt), month);
  }

  @GetMapping("/ranking")
  public StudyRankingResponse getRanking(@RequestParam(defaultValue = "DAY") StudyPeriod period,
      @RequestParam(defaultValue = "FRIEND") StudyRankingScope scope, @AuthenticationPrincipal Jwt jwt) {
    return studyService.getRanking(memberId(jwt), period, scope);
  }

  /** 학과끼리, 학년끼리의 순위 */
  @GetMapping("/ranking/groups")
  public StudyGroupRankingResponse getGroupRanking(@RequestParam(defaultValue = "DAY") StudyPeriod period,
      @RequestParam(defaultValue = "MAJOR") StudyGroupBy by, @AuthenticationPrincipal Jwt jwt) {
    return studyService.getGroupRanking(memberId(jwt), period, by);
  }

  @PutMapping("/ranking")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void joinRanking(@AuthenticationPrincipal Jwt jwt) {
    studyService.joinRanking(memberId(jwt));
  }

  @DeleteMapping("/ranking")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leaveRanking(@AuthenticationPrincipal Jwt jwt) {
    studyService.leaveRanking(memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
