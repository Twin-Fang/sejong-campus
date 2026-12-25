package com.twinfang.sejongcampus.professor.application.controller;

import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorResponse;
import com.twinfang.sejongcampus.professor.application.service.ProfessorService;
import jakarta.validation.constraints.Size;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

// /api/campus 아래라 로그인 없이 볼 수 있다
@RestController
@RequestMapping("/api/campus/professors")
@RequiredArgsConstructor
public class ProfessorController {

  private final ProfessorService professorService;

  @GetMapping
  public List<ProfessorResponse> getProfessors() {
    return professorService.getProfessors();
  }

  // 검색어와 연구분야의 뜻이 가까운 교수의 id를 가까운 순서로 준다. 누를 때마다가 아니라 입력을 멈춘 뒤에 부른다
  @GetMapping("/similar")
  public List<String> getSimilar(@RequestParam @Size(max = 50) String query) {
    return professorService.getSimilarIds(query);
  }

  @GetMapping("/{id}")
  public ProfessorResponse getProfessor(@PathVariable String id) {
    return professorService.getProfessor(id);
  }
}
