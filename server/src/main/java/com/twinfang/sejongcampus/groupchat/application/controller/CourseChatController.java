package com.twinfang.sejongcampus.groupchat.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.request.CourseChatRequest;
import com.twinfang.sejongcampus.groupchat.application.dto.response.CourseChatResponse;
import com.twinfang.sejongcampus.groupchat.application.service.CourseChatService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 내가 이번 학기에 듣는 과목의 채팅방. 대화는 채팅 API를 쓴다 */
@RestController
@RequestMapping("/api/course-chats")
@RequiredArgsConstructor
public class CourseChatController {

  private final CourseChatService courseChatService;

  @GetMapping
  public List<CourseChatResponse> getRooms(@AuthenticationPrincipal Jwt jwt) {
    return courseChatService.getRooms(memberId(jwt));
  }

  /** 들어간다. 돌려주는 id는 대화할 채팅방이다 */
  @PostMapping
  public CreatedResponse enter(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody CourseChatRequest request) {
    return new CreatedResponse(courseChatService.enter(memberId(jwt), request.courseNumber(), request.section()));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
