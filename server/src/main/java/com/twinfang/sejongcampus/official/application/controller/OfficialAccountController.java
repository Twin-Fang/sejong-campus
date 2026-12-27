package com.twinfang.sejongcampus.official.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.application.service.EventService;
import com.twinfang.sejongcampus.official.application.dto.request.OfficialNotifiedRequest;
import com.twinfang.sejongcampus.official.application.dto.request.OfficialOperatorRequest;
import com.twinfang.sejongcampus.official.application.dto.request.OfficialUpdateRequest;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialCandidateResponse;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialOperatorResponse;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialProfileResponse;
import com.twinfang.sejongcampus.official.application.dto.response.OfficialSummaryResponse;
import com.twinfang.sejongcampus.official.application.service.OfficialAccountService;
import com.twinfang.sejongcampus.official.application.service.OfficialOperatorService;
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
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 단체의 글은 /api/feed/members/{id}/posts, 스토리는 /api/stories/members/{id}로 받는다 */
@RestController
@RequestMapping("/api/official-accounts")
@RequiredArgsConstructor
public class OfficialAccountController {

  private final OfficialAccountService accountService;
  private final OfficialOperatorService operatorService;
  private final EventService eventService;

  @GetMapping("/mine")
  public List<OfficialSummaryResponse> getManaged(@AuthenticationPrincipal Jwt jwt) {
    return accountService.getManaged(memberId(jwt));
  }

  @GetMapping("/{id}")
  public OfficialProfileResponse getProfile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return accountService.getProfile(id, memberId(jwt));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody OfficialUpdateRequest request) {
    accountService.update(id, memberId(jwt), request);
  }

  /** 지금이나 앞으로 신청할 수 있는 행사 */
  @GetMapping("/{id}/events")
  public List<EventSummaryResponse> getEvents(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    accountService.getProfile(id, memberId(jwt));
    return eventService.getOpen(id, memberId(jwt));
  }

  @PutMapping("/{id}/follow")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void follow(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    accountService.follow(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/follow")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unfollow(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    accountService.unfollow(id, memberId(jwt));
  }

  @PutMapping("/{id}/follow/notified")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeNotified(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody OfficialNotifiedRequest request) {
    accountService.changeNotified(id, memberId(jwt), request.notified());
  }

  @PutMapping("/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    accountService.report(id, memberId(jwt), request);
  }

  @PutMapping("/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void block(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    accountService.block(id, memberId(jwt));
  }

  @GetMapping("/{id}/operators")
  public List<OfficialOperatorResponse> getOperators(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return operatorService.getOperators(id, memberId(jwt));
  }

  @GetMapping("/{id}/candidate")
  public OfficialCandidateResponse findCandidate(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @RequestParam String studentId) {
    return operatorService.findCandidate(id, memberId(jwt), studentId);
  }

  @PostMapping("/{id}/operators")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addOperator(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody OfficialOperatorRequest request) {
    operatorService.add(id, memberId(jwt), request.studentId());
  }

  @DeleteMapping("/{id}/operators/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resign(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    operatorService.resign(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/operators/{operatorId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeOperator(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID operatorId) {
    operatorService.remove(id, memberId(jwt), operatorId);
  }

  @PutMapping("/{id}/leader/{operatorId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void transfer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID operatorId) {
    operatorService.transfer(id, memberId(jwt), operatorId);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
