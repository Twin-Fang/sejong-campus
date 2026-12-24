package com.twinfang.sejongcampus.space.application.controller;

import com.twinfang.sejongcampus.space.application.dto.request.SpaceReservationRequest;
import com.twinfang.sejongcampus.space.application.service.SpaceService;
import com.twinfang.sejongcampus.space.core.MySeat;
import com.twinfang.sejongcampus.space.core.MySpaces;
import com.twinfang.sejongcampus.space.core.ReadingRoom;
import com.twinfang.sejongcampus.space.core.ReadingRoomMap;
import com.twinfang.sejongcampus.space.core.SpaceDay;
import com.twinfang.sejongcampus.space.core.SpaceKind;
import com.twinfang.sejongcampus.space.core.SpaceReservation;
import com.twinfang.sejongcampus.space.core.SpaceRoom;
import jakarta.validation.Valid;
import java.time.LocalDate;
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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

// 학술정보원 스터디룸, S-Lounge, 열람실. 빈 방과 빈자리는 로그인하지 않아도 본다. 학교 접속은 강의실의 /api/me/classrooms/connection으로 함께 잇는다
@RestController
@RequiredArgsConstructor
public class SpaceController {

  private final SpaceService spaceService;

  @GetMapping("/api/spaces/days")
  public List<SpaceDay> getDays(@RequestParam SpaceKind kind) {
    return spaceService.getDays(kind);
  }

  @GetMapping("/api/spaces/rooms")
  public List<SpaceRoom> getRooms(@RequestParam SpaceKind kind, @RequestParam LocalDate date) {
    return spaceService.getRooms(kind, date);
  }

  @GetMapping("/api/spaces/reading-rooms")
  public List<ReadingRoom> getReadingRooms() {
    return spaceService.getReadingRooms();
  }

  @GetMapping("/api/spaces/reading-rooms/{id}")
  public ReadingRoomMap getReadingRoomMap(@PathVariable int id) {
    return spaceService.getReadingRoomMap(id);
  }

  @GetMapping("/api/me/spaces/seat")
  public MySeat getMySeat(@AuthenticationPrincipal Jwt jwt) {
    return spaceService.getMySeat(UUID.fromString(jwt.getSubject()));
  }

  @GetMapping("/api/me/spaces/reservations")
  public MySpaces getReservations(@AuthenticationPrincipal Jwt jwt) {
    return spaceService.getReservations(UUID.fromString(jwt.getSubject()));
  }

  @PostMapping("/api/me/spaces/reservations")
  public SpaceReservation reserve(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody SpaceReservationRequest request) {
    return spaceService.reserve(UUID.fromString(jwt.getSubject()), request.toSlot(), request.companions());
  }

  @DeleteMapping("/api/me/spaces/reservations/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
    spaceService.cancel(UUID.fromString(jwt.getSubject()), id);
  }
}
