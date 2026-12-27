package com.twinfang.sejongcampus.ecampus.application.controller;

import com.twinfang.sejongcampus.ecampus.application.dto.request.CourseInfoRequest;
import com.twinfang.sejongcampus.ecampus.application.dto.request.CourseNotificationRequest;
import com.twinfang.sejongcampus.ecampus.application.dto.response.CourseInfoResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.CourseNotificationResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusConnectionResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusCourseDetailResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusCoursesResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusPostDetailResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusPostResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusTaskResponse;
import com.twinfang.sejongcampus.ecampus.application.service.EcampusService;
import com.twinfang.sejongcampus.ecampus.core.PostKind;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/ecampus")
@RequiredArgsConstructor
public class EcampusController {

  private final EcampusService ecampusService;

  @GetMapping("/connection")
  public EcampusConnectionResponse getConnection(@AuthenticationPrincipal Jwt jwt) {
    return ecampusService.getConnection(memberId(jwt));
  }

  /** 동의하고 연결한다. 비밀번호를 다시 저장한 뒤에 부르면 멈췄던 모으기를 잇는다 */
  @PostMapping("/connection")
  public EcampusConnectionResponse connect(@AuthenticationPrincipal Jwt jwt) {
    return ecampusService.connect(memberId(jwt));
  }

  /** 모은 것을 바로 지운다 */
  @DeleteMapping("/connection")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void disconnect(@AuthenticationPrincipal Jwt jwt) {
    ecampusService.disconnect(memberId(jwt));
  }

  @PostMapping("/refresh")
  public EcampusConnectionResponse refresh(@AuthenticationPrincipal Jwt jwt) {
    return ecampusService.refresh(memberId(jwt));
  }

  @GetMapping("/courses")
  public EcampusCoursesResponse getCourses(@AuthenticationPrincipal Jwt jwt) {
    return ecampusService.getCourses(memberId(jwt));
  }

  /** 과목 이름 아래에 보일 정보. 모든 과목에 함께 쓴다 */
  @PatchMapping("/course-info")
  public CourseInfoResponse updateCourseInfo(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody CourseInfoRequest request) {
    return ecampusService.updateCourseInfo(memberId(jwt), request);
  }

  /** 모든 과목의 끝내지 않은 과제와 영상. 마감이 가까운 순서다 */
  @GetMapping("/deadlines")
  public List<EcampusTaskResponse> getDeadlines(@AuthenticationPrincipal Jwt jwt) {
    return ecampusService.getDeadlines(memberId(jwt));
  }

  @GetMapping("/courses/{courseId}")
  public EcampusCourseDetailResponse getCourse(@AuthenticationPrincipal Jwt jwt, @PathVariable long courseId) {
    return ecampusService.getCourse(memberId(jwt), courseId);
  }

  /** 전체 알림 설정과 이 설정이 모두 켜져 있을 때만 알린다 */
  @PatchMapping("/courses/{courseId}/notifications")
  public CourseNotificationResponse updateNotifications(@AuthenticationPrincipal Jwt jwt, @PathVariable long courseId,
      @Valid @RequestBody CourseNotificationRequest request) {
    return ecampusService.updateNotifications(memberId(jwt), courseId, request);
  }

  @GetMapping("/courses/{courseId}/posts")
  public PagedModel<EcampusPostResponse> getPosts(@AuthenticationPrincipal Jwt jwt, @PathVariable long courseId, @RequestParam PostKind kind,
      @RequestParam(defaultValue = "0") @Min(0) int page, @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(ecampusService.getPosts(memberId(jwt), courseId, kind, page, size));
  }

  @PutMapping("/courses/{courseId}/posts/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void readPosts(@AuthenticationPrincipal Jwt jwt, @PathVariable long courseId, @RequestParam PostKind kind) {
    ecampusService.readPosts(memberId(jwt), courseId, kind);
  }

  @GetMapping("/posts/{postId}")
  public EcampusPostDetailResponse getPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID postId) {
    return ecampusService.getPost(memberId(jwt), postId);
  }

  @PutMapping("/posts/{postId}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void readPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID postId) {
    ecampusService.readPost(memberId(jwt), postId);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
