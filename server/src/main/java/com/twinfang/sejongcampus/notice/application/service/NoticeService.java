package com.twinfang.sejongcampus.notice.application.service;

import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.analysis.infrastructure.repository.NoticeAnalysisRepository;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeReclassifyRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeDetailResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.OpenNoticeResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.StoredNoticeResponse;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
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
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int UNDATED_VISIBLE_DAYS = 30;

  private final NoticeRepository noticeRepository;
  private final NoticeAnalysisRepository noticeAnalysisRepository;

  @Transactional
  public void upsertAll(List<NoticeUpsertRequest> requests) {
    requests.forEach(this::upsert);
  }

  public List<String> getArticleNos(String source) {
    return noticeRepository.findArticleNosBySource(source);
  }

  public List<StoredNoticeResponse> getStoredNotices(UUID after) {
    return noticeRepository.findTop500ByIdGreaterThanOrderById(after).stream().map(StoredNoticeResponse::from).toList();
  }

  @Transactional
  public void reclassifyAll(List<NoticeReclassifyRequest> requests) {
    Map<UUID, Notice> notices = noticeRepository.findAllById(requests.stream().map(NoticeReclassifyRequest::id).toList()).stream()
        .collect(Collectors.toMap(Notice::getId, Function.identity()));
    requests.stream().filter(request -> notices.containsKey(request.id()))
        .forEach(request -> notices.get(request.id()).reclassify(request));
  }

  public Page<NoticeSummaryResponse> getNotices(Interest category, int page, int size) {
    Pageable pageable = PageRequest.of(page, size, LATEST);
    Page<Notice> notices = category == null
        ? noticeRepository.findAll(pageable)
        : noticeRepository.findByCategory(category, pageable);
    return notices.map(NoticeSummaryResponse::from);
  }

  public List<NoticeStatsResponse> getStats() {
    return noticeRepository.findStats();
  }

  public List<OpenNoticeResponse> getOpenNotices() {
    LocalDate today = LocalDate.now(SEOUL);
    return withDepartments(noticeRepository.findOpen(today, today.minusDays(UNDATED_VISIBLE_DAYS), ExternalSources.NAMES));
  }

  public List<OpenNoticeResponse> getClosingTodayNotices() {
    return withDepartments(noticeRepository.findClosingOn(LocalDate.now(SEOUL), ExternalSources.NAMES));
  }

  public NoticeDetailResponse getNotice(UUID id) {
    Notice notice = noticeRepository.findById(id)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    return NoticeDetailResponse.of(notice,
        noticeAnalysisRepository.findByNoticeId(id).map(NoticeAnalysis::getResult).orElse(null));
  }

  private List<OpenNoticeResponse> withDepartments(List<Notice> notices) {
    return notices.stream()
        .map(notice -> new OpenNoticeResponse(NoticeSummaryResponse.from(notice), DepartmentBoards.departmentsOf(notice.getSource())))
        .toList();
  }

  private void upsert(NoticeUpsertRequest request) {
    Notice notice = noticeRepository.findBySourceAndArticleNo(request.source(), request.articleNo())
        .orElseGet(() -> new Notice(request.source(), request.articleNo()));
    notice.update(request);
    noticeRepository.save(notice);
  }
}
