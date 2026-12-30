package com.twinfang.sejongcampus.appadmin.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.appadmin.infrastructure.config.AppAdminFilter;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageContextResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageResponse;
import com.twinfang.sejongcampus.chat.application.service.AdminChatReportService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportHandleRequest;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse;
import com.twinfang.sejongcampus.community.application.service.AdminCommunityService;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.coursereview.application.dto.request.ReviewModerationRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.response.ReportedReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.service.CourseReviewService;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamModerationRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.AdminExamResponse;
import com.twinfang.sejongcampus.exam.application.service.ExamService;
import com.twinfang.sejongcampus.exam.core.ExamModeration;
import com.twinfang.sejongcampus.feed.application.dto.response.ReportedFeedResponse;
import com.twinfang.sejongcampus.feed.application.service.AdminFeedService;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.member.application.dto.response.ReportedProfileResponse;
import com.twinfang.sejongcampus.member.application.service.ProfileReportService;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizModerationRequest;
import com.twinfang.sejongcampus.quiz.application.dto.response.ReportedQuizResponse;
import com.twinfang.sejongcampus.quiz.application.service.AdminQuizService;
import com.twinfang.sejongcampus.quiz.core.QuizTarget;
import com.twinfang.sejongcampus.search.application.dto.request.AnswerReportStatusRequest;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerReportResponse;
import com.twinfang.sejongcampus.search.application.service.AnswerReportService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 등록한 학생이 앱에서 처리하는 신고. 이용 제한, 족보 삭제 확정, 피드 완전 삭제는 웹에서만 한다 */
@RestController
@RequestMapping("/api/app-admin/reports")
@RequiredArgsConstructor
public class AppAdminReportController {

  private final AdminCommunityService adminCommunityService;
  private final AdminChatReportService adminChatReportService;
  private final AdminFeedService adminFeedService;
  private final CourseReviewService courseReviewService;
  private final ExamService examService;
  private final ProfileReportService profileReportService;
  private final AnswerReportService answerReportService;
  private final AdminQuizService adminQuizService;
  private final FileDownload fileDownload;

  @GetMapping("/community")
  @AdminAccess(AdminPermission.COMMUNITY_REPORT)
  public PagedModel<ReportedContentResponse> getCommunityReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminCommunityService.getReports(open, page, size));
  }

  @PutMapping("/community/{target}/{id}")
  @AdminAccess(AdminPermission.COMMUNITY_REPORT)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleCommunityReport(@PathVariable CommunityTarget target, @PathVariable UUID id,
      @Valid @RequestBody ReportHandleRequest request, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminCommunityService.handleReport(target, id, request.action(), adminName);
  }

  @GetMapping("/community/POST/{id}/files/{fileId}/content")
  @AdminAccess(AdminPermission.COMMUNITY_REPORT)
  public ResponseEntity<Resource> getCommunityFile(@PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(adminCommunityService.getFile(id, fileId), CacheControl.noStore());
  }

  @GetMapping("/chat")
  @AdminAccess(AdminPermission.CHAT_REPORT)
  public PagedModel<ReportedMessageResponse> getChatReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminChatReportService.getReports(open, page, size));
  }

  /** 부를 때마다 관리 기록에 남는다 */
  @GetMapping("/chat/{id}/context")
  @AdminAccess(AdminPermission.CHAT_REPORT)
  public ReportedMessageContextResponse getChatContext(@PathVariable UUID id,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    return adminChatReportService.getContext(id, adminName);
  }

  @PutMapping("/chat/{id}")
  @AdminAccess(AdminPermission.CHAT_REPORT)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleChatReport(@PathVariable UUID id, @Valid @RequestBody ReportHandleRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminChatReportService.handle(id, request.action(), adminName);
  }

  @GetMapping("/chat/{id}/files/{fileId}/content")
  @AdminAccess(AdminPermission.CHAT_REPORT)
  public ResponseEntity<Resource> getChatFile(@PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(adminChatReportService.getFile(id, fileId), CacheControl.noStore());
  }

  @GetMapping("/feed")
  @AdminAccess(AdminPermission.FEED_REPORT)
  public PagedModel<ReportedFeedResponse> getFeedReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminFeedService.getReports(open, page, size));
  }

  @PutMapping("/feed/{target}/{id}")
  @AdminAccess(AdminPermission.FEED_REPORT)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleFeedReport(@PathVariable FeedTarget target, @PathVariable UUID id,
      @Valid @RequestBody ReportHandleRequest request, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminFeedService.handle(target, id, request.action(), adminName);
  }

  @GetMapping("/feed/{target}/{id}/files/{fileId}/content")
  @AdminAccess(AdminPermission.FEED_REPORT)
  public ResponseEntity<Resource> getFeedFile(@PathVariable FeedTarget target, @PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(adminFeedService.getFile(target, id, fileId), CacheControl.noStore());
  }

  @GetMapping("/course-reviews")
  @AdminAccess(AdminPermission.COURSE_REVIEW)
  public PagedModel<ReportedReviewResponse> getCourseReviewReports(@RequestParam(defaultValue = "false") boolean hidden,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(courseReviewService.getReported(hidden, page));
  }

  @PutMapping("/course-reviews/{id}")
  @AdminAccess(AdminPermission.COURSE_REVIEW)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleCourseReviewReport(@PathVariable UUID id, @Valid @RequestBody ReviewModerationRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    courseReviewService.moderate(id, request.action(), adminName);
  }

  @GetMapping("/exams")
  @AdminAccess(AdminPermission.EXAM_REPORT)
  public PagedModel<AdminExamResponse> getExamReports(@RequestParam(defaultValue = "false") boolean removed,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(examService.getForAdmin(removed, page));
  }

  // 삭제를 확정하면 산 학생에게 크레딧을 돌려주므로 웹에서만 한다
  @PutMapping("/exams/{id}")
  @AdminAccess(AdminPermission.EXAM_REPORT)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleExamReport(@PathVariable UUID id, @Valid @RequestBody ExamModerationRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    if (request.action() == ExamModeration.REMOVE) {
      throw new CustomException(ErrorCode.APP_ADMIN_WEB_ONLY);
    }
    examService.moderate(id, request.action(), adminName);
  }

  @GetMapping("/exams/{id}/files/{fileId}/content")
  @AdminAccess(AdminPermission.EXAM_REPORT)
  public ResponseEntity<Resource> getExamFile(@PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(examService.getFileForAdmin(id, fileId), CacheControl.noStore());
  }

  @GetMapping("/profiles")
  @AdminAccess(AdminPermission.PROFILE_REPORT)
  public PagedModel<ReportedProfileResponse> getProfileReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(profileReportService.getReports(open, page, size));
  }

  @PutMapping("/profiles/{memberId}")
  @AdminAccess(AdminPermission.PROFILE_REPORT)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleProfileReport(@PathVariable UUID memberId, @Valid @RequestBody ReportHandleRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    profileReportService.handle(memberId, request.action(), adminName);
  }

  @GetMapping("/quizzes")
  @AdminAccess(AdminPermission.QUIZ)
  public PagedModel<ReportedQuizResponse> getQuizReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminQuizService.getReported(open, page, size));
  }

  @PutMapping("/quizzes/{target}/{id}")
  @AdminAccess(AdminPermission.QUIZ)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleQuizReport(@PathVariable QuizTarget target, @PathVariable UUID id,
      @Valid @RequestBody QuizModerationRequest request, @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    adminQuizService.handleReport(target, id, request.action(), request.reason(), adminName);
  }

  @GetMapping("/quizzes/{target}/{id}/questions/{number}/image")
  @AdminAccess(AdminPermission.QUIZ)
  public ResponseEntity<Resource> getQuizImage(@PathVariable QuizTarget target, @PathVariable UUID id, @PathVariable int number) {
    return fileDownload.respond(target == QuizTarget.ROOM ? adminQuizService.getRoomImage(id, number) : adminQuizService.getQuizImage(id, number),
        CacheControl.noStore());
  }

  @GetMapping("/answers")
  @AdminAccess(AdminPermission.ANSWER_REPORT)
  public PagedModel<AnswerReportResponse> getAnswerReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(answerReportService.getReports(open, page, size));
  }

  // id는 신고한 답변의 질문 기록 ID다
  @PutMapping("/answers/{id}")
  @AdminAccess(AdminPermission.ANSWER_REPORT)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleAnswerReport(@PathVariable UUID id, @Valid @RequestBody AnswerReportStatusRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    answerReportService.changeStatus(id, request.status(), adminName);
  }
}
