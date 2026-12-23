package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.search.application.dto.request.NoticeChunkRequest;
import com.twinfang.sejongcampus.search.application.dto.response.UnembeddedNoticeResponse;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class NoticeChunkService {

  private static final int BATCH_SIZE = 64;

  private final NoticeChunkRepository noticeChunkRepository;

  public List<UnembeddedNoticeResponse> getUnembeddedNotices() {
    return noticeChunkRepository.findUnembedded(BATCH_SIZE);
  }

  @Transactional
  public void replaceChunks(UUID noticeId, List<NoticeChunkRequest> chunks) {
    noticeChunkRepository.replaceChunks(noticeId, chunks);
  }
}
