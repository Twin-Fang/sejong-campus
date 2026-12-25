package com.twinfang.sejongcampus.notice.application.controller;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse;
import java.util.List;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeCategoryCountResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeDetailResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.OpenNoticeResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.UpcomingNoticeResponse;
import com.twinfang.sejongcampus.notice.application.service.NoticeService;
import com.twinfang.sejongcampus.notice.application.service.UpcomingNoticeService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/notices")
@RequiredArgsConstructor
public class NoticeController {

  private final NoticeService noticeService;
  private final UpcomingNoticeService upcomingNoticeService;

  @GetMapping
  public PagedModel<NoticeSummaryResponse> getNotices(
      @RequestParam(required = false) Interest category,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(noticeService.getNotices(category, page, size));
  }

  // 게시판마다 몇 건을 어느 날짜까지 모았는지 본다
  @GetMapping("/stats")
  public List<NoticeStatsResponse> getStats() {
    return noticeService.getStats();
  }

  @GetMapping("/open")
  public PagedModel<NoticeSummaryResponse> getOpenNotices(
      @RequestParam(required = false) Interest category,
      @RequestParam(required = false) String department,
      @RequestParam(defaultValue = "false") boolean departmentOnly,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(noticeService.getOpenNotices(category, department, departmentOnly, page, size));
  }

  @GetMapping("/open/categories")
  public List<NoticeCategoryCountResponse> getOpenNoticeCategories(@RequestParam(required = false) String department) {
    return noticeService.getOpenNoticeCategories(department);
  }

  @GetMapping("/closing-today")
  public List<OpenNoticeResponse> getClosingTodayNotices() {
    return noticeService.getClosingTodayNotices();
  }

  @GetMapping("/upcoming")
  public List<UpcomingNoticeResponse> getUpcomingNotices() {
    return upcomingNoticeService.getUpcomingNotices();
  }

  @GetMapping("/{id}")
  public NoticeDetailResponse getNotice(@PathVariable UUID id) {
    return noticeService.getNotice(id);
  }

  @GetMapping("/{id}/similar")
  public List<NoticeSummaryResponse> getSimilarNotices(@PathVariable UUID id) {
    return noticeService.getSimilarNotices(id);
  }
}
