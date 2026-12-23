package com.twinfang.sejongcampus.notice.application.controller;

import com.twinfang.sejongcampus.notice.application.dto.request.NoticeReclassifyRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.SourceCheckRequest;
import com.twinfang.sejongcampus.notice.application.dto.response.SourceCheckTargetResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.StoredNoticeResponse;
import com.twinfang.sejongcampus.notice.application.service.NoticeService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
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
  public List<String> getArticleNumbers(@RequestParam String source) {
    return noticeService.getArticleNos(source);
  }

  // 규칙을 고친 뒤 저장된 공지에 다시 적용할 때 쓴다. 마지막으로 받은 id를 넘기면 그다음 공지를 준다
  @GetMapping
  public List<StoredNoticeResponse> getStoredNotices(@RequestParam(defaultValue = "00000000-0000-0000-0000-000000000000") UUID after) {
    return noticeService.getStoredNotices(after);
  }

  @PatchMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reclassifyNotices(@RequestBody List<@Valid NoticeReclassifyRequest> requests) {
    noticeService.reclassifyAll(requests);
  }

  // 원문이 아직 있는지 확인할 공지. 이미 사라졌다고 표시한 공지도 준다
  @GetMapping("/source-checks")
  public List<SourceCheckTargetResponse> getSourceCheckTargets() {
    return noticeService.getSourceCheckTargets();
  }

  @PutMapping("/source-checks")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void saveSourceChecks(@RequestBody List<@Valid SourceCheckRequest> requests) {
    noticeService.saveSourceChecks(requests);
  }
}
