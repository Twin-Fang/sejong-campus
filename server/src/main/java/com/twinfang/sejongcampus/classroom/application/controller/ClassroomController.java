package com.twinfang.sejongcampus.classroom.application.controller;

import com.twinfang.sejongcampus.auth.application.service.AuthService;
import com.twinfang.sejongcampus.classroom.application.dto.request.ReservationRequest;
import com.twinfang.sejongcampus.classroom.application.dto.request.SchoolConnectRequest;
import com.twinfang.sejongcampus.classroom.application.service.ClassroomService;
import com.twinfang.sejongcampus.classroom.core.Classroom;
import com.twinfang.sejongcampus.classroom.core.ClassroomSlot;
import com.twinfang.sejongcampus.classroom.core.Reservation;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/classrooms")
@RequiredArgsConstructor
public class ClassroomController {

  private final ClassroomService classroomService;
  private final AuthService authService;

  // 학교 접속이 끊기면 SCHOOL_LOGIN_REQUIRED로 답한다. 비밀번호를 다시 받아 이 주소로 잇는다
  @PostMapping("/connection")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void connect(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody SchoolConnectRequest request, HttpServletRequest httpRequest) {
    authService.connectSchool(UUID.fromString(jwt.getSubject()), request.password(), httpRequest.getRemoteAddr());
  }

  @GetMapping
  public List<Classroom> findFree(@AuthenticationPrincipal Jwt jwt, @RequestParam LocalDate date,
      @RequestParam LocalTime start, @RequestParam LocalTime end, @RequestParam int people) {
    return classroomService.findFree(UUID.fromString(jwt.getSubject()), new ClassroomSlot(date, start, end, people));
  }

  @GetMapping("/reservations")
  public List<Reservation> getReservations(@AuthenticationPrincipal Jwt jwt) {
    return classroomService.getReservations(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/reservations/{number}/permit")
  public ResponseEntity<byte[]> getPermit(@AuthenticationPrincipal Jwt jwt, @PathVariable String number) {
    return ResponseEntity.ok()
        .contentType(MediaType.APPLICATION_PDF)
        .cacheControl(CacheControl.noStore())
        .body(classroomService.makePermit(UUID.fromString(jwt.getSubject()), number));
  }

  @PostMapping("/reservations")
  public Reservation reserve(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ReservationRequest request) {
    return classroomService.reserve(UUID.fromString(jwt.getSubject()), request.classroomId(), request.toSlot(), request.toForm());
  }
}
