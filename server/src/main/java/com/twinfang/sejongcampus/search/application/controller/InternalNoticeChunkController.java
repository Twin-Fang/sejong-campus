package com.twinfang.sejongcampus.search.application.controller;

import com.twinfang.sejongcampus.search.application.dto.request.NoticeChunkRequest;
import com.twinfang.sejongcampus.search.application.dto.response.UnembeddedNoticeResponse;
import com.twinfang.sejongcampus.search.application.service.NoticeChunkService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/internal/notices")
@RequiredArgsConstructor
public class InternalNoticeChunkController {

  private final NoticeChunkService noticeChunkService;

  @GetMapping("/unembedded")
  public List<UnembeddedNoticeResponse> getUnembeddedNotices() {
    return noticeChunkService.getUnembeddedNotices();
  }

  @PutMapping("/{noticeId}/chunks")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void replaceChunks(@PathVariable UUID noticeId, @RequestBody @NotEmpty List<@Valid NoticeChunkRequest> chunks) {
    noticeChunkService.replaceChunks(noticeId, chunks);
  }
}
