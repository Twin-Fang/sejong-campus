package com.twinfang.sejongcampus.analysis.application.service;

import com.twinfang.sejongcampus.analysis.application.dto.request.AnalysisSaveRequest;
import com.twinfang.sejongcampus.analysis.application.dto.response.AnalysisTargetResponse;
import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.analysis.infrastructure.repository.NoticeAnalysisRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class NoticeAnalysisService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 마감일이 없는 공지는 이 기간 안에 올라온 것만 분석한다
  private static final int RECENT_DAYS = 30;

  private final NoticeAnalysisRepository noticeAnalysisRepository;
  private final NoticeRepository noticeRepository;

  public List<AnalysisTargetResponse> getTargets() {
    LocalDate today = LocalDate.now(SEOUL);
    return noticeAnalysisRepository.findTargets(today, today.minusDays(RECENT_DAYS), ExternalSources.NAMES);
  }

  @Transactional
  public void save(UUID noticeId, AnalysisSaveRequest request) {
    if (!noticeRepository.existsById(noticeId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    NoticeAnalysis analysis = noticeAnalysisRepository.findByNoticeId(noticeId).orElseGet(() -> new NoticeAnalysis(noticeId));
    analysis.update(request.contentHash(), request.model(), request.result());
    noticeAnalysisRepository.save(analysis);
  }
}
