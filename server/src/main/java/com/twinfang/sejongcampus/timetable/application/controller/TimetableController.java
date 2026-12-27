package com.twinfang.sejongcampus.timetable.application.controller;

import com.twinfang.sejongcampus.timetable.application.dto.request.TimetableRequest;
import com.twinfang.sejongcampus.timetable.application.dto.response.LectureSearchResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.TimetablesResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.TimetablesResponse.TimetableResponse;
import com.twinfang.sejongcampus.timetable.application.service.TimetableImportService;
import com.twinfang.sejongcampus.timetable.application.service.TimetableService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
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
@RequestMapping("/api/me/timetables")
@RequiredArgsConstructor
public class TimetableController {

  private final TimetableService timetableService;
  private final TimetableImportService timetableImportService;

  @GetMapping
  public TimetablesResponse getTimetables(@AuthenticationPrincipal Jwt jwt) {
    return timetableService.getTimetables(toMemberId(jwt));
  }

  @GetMapping("/lectures")
  public LectureSearchResponse search(@AuthenticationPrincipal Jwt jwt, @RequestParam int year, @RequestParam String termCode,
      @RequestParam(defaultValue = "") @Size(max = 100) String query, @RequestParam(defaultValue = "50") int limit) {
    return timetableService.search(toMemberId(jwt), year, termCode, query, limit);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public TimetableResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody TimetableRequest request) {
    return timetableService.create(toMemberId(jwt), request);
  }

  // 학교 접속이 끊기면 SCHOOL_LOGIN_REQUIRED로 답한다
  @PostMapping("/import")
  public TimetablesResponse importTaken(@AuthenticationPrincipal Jwt jwt) {
    return timetableImportService.importTaken(toMemberId(jwt));
  }

  @PutMapping("/{id}")
  public TimetableResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody TimetableRequest request) {
    return timetableService.update(toMemberId(jwt), id, request);
  }

  @PutMapping("/{id}/main")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeMain(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    timetableService.changeMain(toMemberId(jwt), id);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    timetableService.delete(toMemberId(jwt), id);
  }

  private UUID toMemberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
