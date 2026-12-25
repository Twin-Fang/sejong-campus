package com.twinfang.sejongcampus.professor.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.professor.application.dto.request.ProfessorRequest;
import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorCollectedAtResponse;
import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorResponse;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import com.twinfang.sejongcampus.search.application.service.SimilarSearch;
import java.util.List;
import java.util.regex.Pattern;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProfessorService {

  // 인공지능, 로봇, 보안처럼 분야를 적은 말은 0.59~0.75에서 맞는 교수가 나오고, 0.76부터는 상관없는 교수가 늘어난다(#914에서 잰 값)
  private static final double MAX_DISTANCE = 0.75;
  // 인공지능은 150명쯤 나온다. 연구분야를 영어로 적은 교수가 50번째 뒤에도 있어 짧게 자르지 않는다
  private static final int SIMILAR_LIMIT = 200;
  // "인공지능 교수"를 그대로 견주면 "교수" 때문에 거의 모든 교수가 가깝게 나온다
  private static final Pattern SUFFIX = Pattern.compile("(교수님?|연구실|랩실?)\\s*$");

  private final ProfessorRepository professorRepository;
  private final SimilarSearch similarSearch;

  public List<ProfessorResponse> getProfessors() {
    return professorRepository.findAll().stream().map(ProfessorResponse::from).toList();
  }

  public ProfessorResponse getProfessor(String id) {
    return professorRepository.findByKey(id)
        .map(ProfessorResponse::from)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  public List<String> getSimilarIds(String query) {
    String field = SUFFIX.matcher(query).replaceAll("");
    // 교수 이름을 찾는 말은 뜻을 견주면 상관없는 교수만 나온다
    if (professorRepository.existsNameStartingWith(SearchText.normalize(field))) {
      return List.of();
    }
    return similarSearch.find(field, embedding -> professorRepository.findSimilarKeys(embedding, MAX_DISTANCE, SIMILAR_LIMIT));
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
