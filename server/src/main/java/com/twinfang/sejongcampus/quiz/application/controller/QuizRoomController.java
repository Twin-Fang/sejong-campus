package com.twinfang.sejongcampus.quiz.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizAnswerRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizJoinRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizNumberRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizReportRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRoomRequest;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRoomSettings;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizShareRequest;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizHostingResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizPulseResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizRoomResponse;
import com.twinfang.sejongcampus.quiz.application.service.QuizRoomService;
import com.twinfang.sejongcampus.quiz.application.service.QuizShareService;
import com.twinfang.sejongcampus.quiz.application.service.QuizViewService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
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

/** 함께 푸는 방. 구경(watch, pulse, 문제의 사진)은 로그인 없이 볼 수 있다. 방장이 방을 바꾸면 바뀐 방을 준다 */
@RestController
@RequestMapping("/api/quizzes")
@RequiredArgsConstructor
public class QuizRoomController {

  private final QuizRoomService roomService;
  private final QuizViewService viewService;
  private final QuizShareService shareService;
  private final FileDownload fileDownload;

  @PostMapping("/rooms")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody QuizRoomRequest request) {
    return new CreatedResponse(roomService.create(memberId(jwt), request));
  }

  /** 내가 방장이고 아직 끝나지 않은 방 */
  @GetMapping("/rooms/hosting")
  public List<QuizHostingResponse> getHosting(@AuthenticationPrincipal Jwt jwt) {
    return viewService.getHosting(memberId(jwt));
  }

  /** 네 글자 코드의 방을 찾는다. 코드를 하나씩 넣어 보지 못하게 로그인한 학생만 쓴다 */
  @GetMapping("/room-codes/{code}")
  public CreatedResponse findByCode(@PathVariable String code) {
    return new CreatedResponse(roomService.findByCode(code));
  }

  @GetMapping("/rooms/{id}/watch")
  public QuizRoomResponse watch(@PathVariable UUID id) {
    return viewService.getRoom(id, null);
  }

  /** watcherId는 구경하는 화면만 보낸다 */
  @GetMapping("/rooms/{id}/pulse")
  public QuizPulseResponse getPulse(@PathVariable UUID id, @RequestParam(required = false) UUID watcherId) {
    return viewService.getPulse(id, watcherId);
  }

  /** 방장의 화면은 pulse 대신 이것을 부른다. 10초 동안 부르지 않으면 연결이 끊긴 것으로 본다 */
  @PostMapping("/rooms/{id}/host-pulse")
  public QuizPulseResponse getHostPulse(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return viewService.getHostPulse(id, memberId(jwt));
  }

  @GetMapping("/rooms/{id}")
  public QuizRoomResponse getRoom(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return viewService.getRoom(id, memberId(jwt));
  }

  @GetMapping("/rooms/{id}/questions/{number}/image")
  public ResponseEntity<Resource> getImage(@PathVariable UUID id, @PathVariable int number) {
    return fileDownload.respondRechecked(viewService.getRoomImage(id, number));
  }

  @PutMapping("/rooms/{id}/participation")
  public QuizRoomResponse join(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @RequestBody QuizJoinRequest request) {
    roomService.join(id, memberId(jwt), request.nickname());
    return viewService.getRoom(id, memberId(jwt));
  }

  @DeleteMapping("/rooms/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    roomService.leave(id, memberId(jwt));
  }

  @PutMapping("/rooms/{id}/settings")
  public QuizRoomResponse changeSettings(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizRoomSettings request) {
    roomService.changeSettings(id, memberId(jwt), request);
    return viewService.getRoom(id, memberId(jwt));
  }

  @PostMapping("/rooms/{id}/next")
  public QuizRoomResponse next(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizNumberRequest request) {
    roomService.next(id, memberId(jwt), request.number());
    return viewService.getRoom(id, memberId(jwt));
  }

  @PostMapping("/rooms/{id}/stop")
  public QuizRoomResponse stop(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizNumberRequest request) {
    roomService.stop(id, memberId(jwt), request.number());
    return viewService.getRoom(id, memberId(jwt));
  }

  @PostMapping("/rooms/{id}/end")
  public QuizRoomResponse end(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    roomService.end(id, memberId(jwt));
    return viewService.getRoom(id, memberId(jwt));
  }

  @PostMapping("/rooms/{id}/again")
  public QuizRoomResponse playAgain(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    roomService.playAgain(id, memberId(jwt));
    return viewService.getRoom(id, memberId(jwt));
  }

  /** 맞았는지는 문제가 끝난 뒤에 방을 다시 받아야 보인다 */
  @PostMapping("/rooms/{id}/answers")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void answer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizAnswerRequest request) {
    roomService.answer(id, memberId(jwt), request);
  }

  @PostMapping("/rooms/{id}/shares")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void share(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizShareRequest request) {
    shareService.share(id, memberId(jwt), request);
  }

  @PostMapping("/rooms/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody QuizReportRequest request) {
    roomService.report(id, memberId(jwt), request);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
