package com.twinfang.sejongcampus.graduate.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.graduate.application.dto.request.GraduateSchoolSaveRequest;
import com.twinfang.sejongcampus.graduate.application.dto.response.GraduateSchoolCheckResponse;
import com.twinfang.sejongcampus.graduate.application.dto.response.GraduateSchoolResponse;
import com.twinfang.sejongcampus.graduate.infrastructure.entity.GraduateSchool;
import com.twinfang.sejongcampus.graduate.infrastructure.repository.GraduateSchoolRepository;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class GraduateSchoolService {

  // worker/app/sources.py의 게시판 이름과 같아야 한다. 화면에도 이 순서로 나온다
  private static final List<String> NAMES = List.of(
      "일반대학원", "경영전문대학원", "공공정책대학원", "교육대학원", "관광대학원", "융합예술대학원", "산업대학원");

  private final GraduateSchoolRepository graduateSchoolRepository;
  private final NoticeRepository noticeRepository;

  public List<GraduateSchoolResponse> getSchools() {
    Map<String, GraduateSchool> schools = graduateSchoolRepository.findAll().stream()
        .collect(Collectors.toMap(GraduateSchool::getName, Function.identity()));
    return NAMES.stream().map(name -> GraduateSchoolResponse.of(name, schools.get(name))).toList();
  }

  public List<NoticeSummaryResponse> getNotices(String name) {
    requireKnown(name);
    return noticeRepository.findTop10BySourceAndSourceGoneAtIsNullOrderByPublishedAtDescCreatedAtDesc(name).stream()
        .map(NoticeSummaryResponse::from)
        .toList();
  }

  public List<GraduateSchoolCheckResponse> getChecks() {
    return graduateSchoolRepository.findAll().stream()
        .map(school -> new GraduateSchoolCheckResponse(school.getName(), school.getContentHash(), school.getCheckedAt()))
        .toList();
  }

  @Transactional
  public void save(String name, GraduateSchoolSaveRequest request) {
    requireKnown(name);
    GraduateSchool school = graduateSchoolRepository.findByName(name).orElseGet(() -> new GraduateSchool(name));
    if (request.result() != null) {
      school.update(request.contentHash(), request.result());
    } else if (!request.contentHash().equals(school.getContentHash())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    school.check();
    graduateSchoolRepository.save(school);
  }

  private void requireKnown(String name) {
    if (!NAMES.contains(name)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }
}
