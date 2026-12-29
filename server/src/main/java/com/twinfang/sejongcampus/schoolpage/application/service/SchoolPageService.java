package com.twinfang.sejongcampus.schoolpage.application.service;

import com.twinfang.sejongcampus.schoolpage.application.dto.request.SchoolPageRequest;
import com.twinfang.sejongcampus.schoolpage.application.dto.response.SchoolPageCollectedResponse;
import com.twinfang.sejongcampus.schoolpage.infrastructure.repository.SchoolPageRepository;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class SchoolPageService {

  // 매주 다시 읽으므로 이만큼 읽히지 않은 쪽은 학교가 없앤 것으로 본다
  private static final int GONE_DAYS = 30;

  private final SchoolPageRepository schoolPageRepository;

  public List<SchoolPageCollectedResponse> getCollected() {
    return schoolPageRepository.findCollected();
  }

  @Transactional
  public void replace(SchoolPageRequest page) {
    schoolPageRepository.deleteByUrlOrCollectedBefore(page.url(), GONE_DAYS);
    schoolPageRepository.insert(page);
  }
}
