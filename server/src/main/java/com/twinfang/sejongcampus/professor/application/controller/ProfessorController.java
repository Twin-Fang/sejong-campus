package com.twinfang.sejongcampus.professor.application.controller;

import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorResponse;
import com.twinfang.sejongcampus.professor.application.service.ProfessorService;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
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

  @GetMapping("/{id}")
  public ProfessorResponse getProfessor(@PathVariable String id) {
    return professorService.getProfessor(id);
  }
}
