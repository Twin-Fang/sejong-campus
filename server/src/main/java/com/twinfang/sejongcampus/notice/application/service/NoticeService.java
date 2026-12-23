package com.twinfang.sejongcampus.notice.application.service;

import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeDetailResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class NoticeService {

  private static final Sort LATEST = Sort.by(Sort.Direction.DESC, "publishedAt", "createdAt", "id");

  private final NoticeRepository noticeRepository;

  @Transactional
  public void upsertAll(List<NoticeUpsertRequest> requests) {
    requests.forEach(this::upsert);
  }

  public List<String> getArticleNos(String category) {
    return noticeRepository.findArticleNosByCategory(category);
  }

  public Page<NoticeSummaryResponse> getNotices(String category, int page, int size) {
    Pageable pageable = PageRequest.of(page, size, LATEST);
    Page<Notice> notices = category == null
        ? noticeRepository.findAll(pageable)
        : noticeRepository.findByCategory(category, pageable);
    return notices.map(NoticeSummaryResponse::from);
  }

  public NoticeDetailResponse getNotice(UUID id) {
    return noticeRepository.findById(id)
        .map(NoticeDetailResponse::from)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void upsert(NoticeUpsertRequest request) {
    Notice notice = noticeRepository.findByCategoryAndArticleNo(request.category(), request.articleNo())
        .orElseGet(() -> new Notice(request.category(), request.articleNo()));
    notice.update(request.title(), request.content(), request.department(), request.publishedAt(), request.url(),
        request.attachments());
    noticeRepository.save(notice);
  }
}
