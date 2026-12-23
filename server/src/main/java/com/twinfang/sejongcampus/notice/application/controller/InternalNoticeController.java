package com.twinfang.sejongcampus.notice.application.controller;

import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import com.twinfang.sejongcampus.notice.application.service.NoticeService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/internal/notices")
@RequiredArgsConstructor
public class InternalNoticeController {

  private final NoticeService noticeService;

  @PutMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void upsertNotices(@RequestBody List<@Valid NoticeUpsertRequest> requests) {
    noticeService.upsertAll(requests);
  }

  @GetMapping("/article-numbers")
  public List<String> getArticleNumbers(@RequestParam String category) {
    return noticeService.getArticleNos(category);
  }
}
