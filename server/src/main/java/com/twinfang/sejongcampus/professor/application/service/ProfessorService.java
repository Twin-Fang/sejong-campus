package com.twinfang.sejongcampus.professor.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.professor.application.dto.request.ProfessorRequest;
import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorCollectedAtResponse;
import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorResponse;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Slf4j
@Service
@RequiredArgsConstructor
public class ProfessorService {

  private static final int MIN_QUERY_LENGTH = 2;
  // "인공지능 교수"를 그대로 견주면 "교수" 때문에 거의 모든 교수가 가깝게 나온다
  private static final Pattern SUFFIX = Pattern.compile("(교수님?|연구실|랩실?)\\s*$");
  // "인공ㅈ"처럼 받침이나 모음이 아직 붙지 않은 글자
  private static final Pattern UNFINISHED = Pattern.compile("[\\u1100-\\u11ff]");

  private final ProfessorRepository professorRepository;
  private final SimilarProfessorFinder similarProfessorFinder;

  public List<ProfessorResponse> getProfessors() {
    return professorRepository.findAll().stream().map(ProfessorResponse::from).toList();
  }

  public ProfessorResponse getProfessor(String id) {
    return professorRepository.findByKey(id)
        .map(ProfessorResponse::from)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // 글자로 찾은 결과에 덧붙이는 것이라 AI 서버가 멈추면 오류 대신 빈 목록을 준다
  public List<String> getSimilarIds(String query) {
    String field = SUFFIX.matcher(query).replaceAll("").strip().toLowerCase(Locale.ROOT);
    String text = SearchText.normalize(field);
    // 글자를 치는 중이거나 교수 이름을 찾는 말은 뜻을 견주면 상관없는 교수만 나온다
    if (text.length() < MIN_QUERY_LENGTH || UNFINISHED.matcher(text).find() || professorRepository.existsNameStartingWith(text)) {
      return List.of();
    }
    try {
      return similarProfessorFinder.find(field);
    } catch (CustomException e) {
      log.warn("뜻이 비슷한 교수를 찾지 못해 빈 목록을 준다: {}", e.getErrorCode());
      return List.of();
    }
  }

  public ProfessorCollectedAtResponse getCollectedAt() {
    return new ProfessorCollectedAtResponse(professorRepository.findCollectedAt());
  }

  // 학교를 떠난 교수가 남지 않게 통째로 바꾼다
  @Transactional
  public void replaceAll(List<ProfessorRequest> professors) {
    professorRepository.deleteAll();
    professors.forEach(professorRepository::insert);
  }
}
