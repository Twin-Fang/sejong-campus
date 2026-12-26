package com.twinfang.sejongcampus.event.application.controller;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.application.exception.ErrorResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventTicketResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventsResponse;
import com.twinfang.sejongcampus.event.application.service.EntryDesk;
import com.twinfang.sejongcampus.event.application.service.EventService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 학생의 행사 신청 */
@RestController
@RequestMapping("/api/events")
@RequiredArgsConstructor
public class EventController {

  private final EventService eventService;
  private final EntryDesk entryDesk;

  @GetMapping
  public EventsResponse getEvents(@AuthenticationPrincipal Jwt jwt) {
    return eventService.getEvents(memberId(jwt));
  }

  @GetMapping("/past")
  public PagedModel<EventSummaryResponse> getPast(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(eventService.getPast(memberId(jwt), page, size));
  }

  /** 신청하기 전에 한 시간 안에 한 번은 불러야 한다. 이때 신청할 수 있는 사람인지 확인해 둔다 */
  @GetMapping("/{id}")
  public EventResponse getEvent(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return eventService.getEvent(id, memberId(jwt));
  }

  /** 모든 방식이 이 주소로 신청한다. 몰릴 때 거절마다 로그를 남기지 않도록 오류를 여기서 바로 답한다 */
  @PostMapping("/{id}/entries")
  public ResponseEntity<Object> apply(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    try {
      return ResponseEntity.ok(entryDesk.apply(id, memberId(jwt)));
    } catch (CustomException e) {
      HttpStatus status = e.getErrorCode().getHttpStatus();
      ResponseEntity.BodyBuilder builder = ResponseEntity.status(status);
      if (status == HttpStatus.TOO_MANY_REQUESTS || status == HttpStatus.SERVICE_UNAVAILABLE) {
        builder.header(HttpHeaders.RETRY_AFTER, e.getErrorCode() == ErrorCode.ENTRY_TOO_FAST ? "10" : "1");
      }
      return builder.body(ErrorResponse.of(e.getErrorCode()));
    }
  }

  @DeleteMapping("/{id}/entries/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelEntry(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    eventService.cancelEntry(id, memberId(jwt));
  }

  @GetMapping("/{id}/ticket")
  public EventTicketResponse getTicket(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return eventService.getTicket(id, memberId(jwt));
  }

  /** 여는 시각 10분 전에 알림을 받는다 */
  @PutMapping("/{id}/alarm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addAlarm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    eventService.addAlarm(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/alarm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeAlarm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    eventService.removeAlarm(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
