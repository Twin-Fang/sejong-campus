package com.twinfang.sejongcampus.game.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameJoinRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameRoomRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameSetupRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameShareRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameSpinRequest;
import com.twinfang.sejongcampus.game.application.dto.response.GameFoodsResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GamePulseResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameRoomResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameStatusResponse;
import com.twinfang.sejongcampus.game.application.service.GameFoodService;
import com.twinfang.sejongcampus.game.application.service.GameRoomService;
import com.twinfang.sejongcampus.game.application.service.GameShareService;
import com.twinfang.sejongcampus.game.core.GameResult.Food;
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

/** 게임 목록, 음식, 구경(watch, pulse)은 로그인 없이 볼 수 있다 */
@RestController
@RequestMapping("/api/games")
@RequiredArgsConstructor
public class GameController {

  private final GameRoomService roomService;
  private final GameFoodService foodService;
  private final GameShareService shareService;

  @GetMapping
  public List<GameStatusResponse> getGames() {
    return roomService.getGames();
  }

  @GetMapping("/foods")
  public GameFoodsResponse getFoods() {
    return foodService.getFoods();
  }

  @GetMapping("/cafeteria-menus")
  public List<Food> getCafeteriaMenus() {
    return foodService.getCafeteriaMenus();
  }

  @GetMapping("/rooms/{id}/watch")
  public GameRoomResponse watch(@PathVariable UUID id) {
    return roomService.getRoom(id, null);
  }

  /** watcherId는 구경하는 화면만 보낸다 */
  @GetMapping("/rooms/{id}/pulse")
  public GamePulseResponse getPulse(@PathVariable UUID id, @RequestParam(required = false) UUID watcherId) {
    return roomService.getPulse(id, watcherId);
  }

  @GetMapping("/rooms/{id}")
  public GameRoomResponse getRoom(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return roomService.getRoom(id, memberId(jwt));
  }

  /** 네 글자 코드의 방을 찾는다. 코드를 하나씩 넣어 보지 못하게 로그인한 학생만 쓴다 */
  @GetMapping("/room-codes/{code}")
  public CreatedResponse findByCode(@PathVariable String code) {
    return new CreatedResponse(roomService.findByCode(code));
  }

  @PostMapping("/rooms")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody GameRoomRequest request) {
    return new CreatedResponse(roomService.create(memberId(jwt), request));
  }

  @PutMapping("/rooms/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void join(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GameJoinRequest request) {
    roomService.join(id, memberId(jwt), request.nickname());
  }

  @DeleteMapping("/rooms/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    roomService.leave(id, memberId(jwt));
  }

  @PutMapping("/rooms/{id}/setup")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeSetup(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GameSetupRequest request) {
    roomService.changeSetup(id, memberId(jwt), request);
  }

  /** 돌린 뒤의 방을 준다. 결과는 돌기 시작한 뒤에 다시 받아야 보인다 */
  @PostMapping("/rooms/{id}/spins")
  public GameRoomResponse spin(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GameSpinRequest request) {
    roomService.spin(id, memberId(jwt), request.spinCount());
    return roomService.getRoom(id, memberId(jwt));
  }

  @PostMapping("/rooms/{id}/shares")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void share(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GameShareRequest request) {
    shareService.share(id, memberId(jwt), request);
  }

  @PostMapping("/rooms/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    roomService.report(id, memberId(jwt), request);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
