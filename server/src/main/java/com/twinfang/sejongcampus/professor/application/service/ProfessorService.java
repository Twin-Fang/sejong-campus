package com.twinfang.sejongcampus.professor.application.service;

import com.twinfang.sejongcampus.professor.application.dto.request.ProfessorRequest;
import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorCollectedAtResponse;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProfessorService {

  private final ProfessorRepository professorRepository;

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
