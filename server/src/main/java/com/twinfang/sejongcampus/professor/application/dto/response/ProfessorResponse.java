package com.twinfang.sejongcampus.professor.application.dto.response;

import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository.KeyedProfessor;
import java.util.List;

// 응답 모양은 web/lib/api.ts의 Professor와 같다. 학과 페이지에 없는 값은 빈 문자열이고 homepageUrl과 phdkimUrl만 null이다
public record ProfessorResponse(String id, String name, String position, List<String> departments, String major,
    String researchField, String office, String homepageUrl, String sourceUrl, String phdkimUrl) {

  public static ProfessorResponse from(KeyedProfessor professor) {
    return new ProfessorResponse(professor.id(), professor.name(), professor.position(),
        List.of(professor.department().split(", ")), professor.major(), professor.researchField(), professor.office(),
        professor.homepageUrl(), professor.sourceUrl(), professor.phdkimUrl());
  }
}
