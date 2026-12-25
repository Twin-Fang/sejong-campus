package com.twinfang.sejongcampus.event.application.controller;

import com.twinfang.sejongcampus.club.application.controller.RosterDownload;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.event.application.dto.request.EventCheckInRequest;
import com.twinfang.sejongcampus.event.application.dto.request.EventRequest;
import com.twinfang.sejongcampus.event.application.dto.response.EventCheckInResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventOptionsResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventPassResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventPersonResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventStatusResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.application.service.EventHostService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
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

/** 행사를 올린 운영진이 하는 일. 그 행사를 올린 곳의 운영진만 할 수 있다 */
@RestController
@RequestMapping("/api/events")
@RequiredArgsConstructor
public class EventHostController {

  private final EventHostService eventHostService;
  private final RosterDownload rosterDownload;

  @GetMapping("/options")
  public EventOptionsResponse getOptions(@AuthenticationPrincipal Jwt jwt) {
    return eventHostService.getOptions(memberId(jwt));
  }

  /** 내가 맡은 곳에서 올린 행사 */
  @GetMapping("/hosted")
  public PagedModel<EventSummaryResponse> getHosted(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(eventHostService.getHosted(memberId(jwt), page, size));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody EventRequest request) {
    return new CreatedResponse(eventHostService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody EventRequest request) {
    eventHostService.update(id, memberId(jwt), request);
  }

  @PostMapping("/{id}/cancel")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    eventHostService.cancel(id, memberId(jwt));
  }

  @GetMapping("/{id}/status")
  public EventStatusResponse getStatus(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return eventHostService.getStatus(id, memberId(jwt));
  }

  @GetMapping("/{id}/entries")
  public PagedModel<EventPersonResponse> getPeople(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @RequestParam(defaultValue = "") @Size(max = 50, message = "검색어는 50자까지 쓸 수 있어요.") String q,
      @RequestParam(defaultValue = "0") @Min(0) int page, @RequestParam(defaultValue = "50") @Min(1) @Max(100) int size) {
    return new PagedModel<>(eventHostService.getPeople(id, memberId(jwt), q, page, size));
  }

  @GetMapping("/{id}/entries/download")
  public ResponseEntity<String> download(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return rosterDownload.respond(eventHostService.download(id, memberId(jwt)));
  }

  /** 늦었거나 취소한 자리를 다음 순번에게 넘긴다 */
  @PostMapping("/{id}/pass")
  public EventPassResponse pass(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return eventHostService.pass(id, memberId(jwt));
  }

  @PostMapping("/{id}/check-ins")
  public EventCheckInResponse checkIn(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody EventCheckInRequest request) {
    return eventHostService.checkIn(id, memberId(jwt), request);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
