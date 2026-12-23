package com.twinfang.sejongcampus.professor.application.controller;

import com.twinfang.sejongcampus.professor.application.dto.request.ProfessorRequest;
import com.twinfang.sejongcampus.professor.application.dto.response.ProfessorCollectedAtResponse;
import com.twinfang.sejongcampus.professor.application.service.ProfessorService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/internal/professors")
@RequiredArgsConstructor
public class InternalProfessorController {

  private final ProfessorService professorService;

  @GetMapping("/collected-at")
  public ProfessorCollectedAtResponse getCollectedAt() {
    return professorService.getCollectedAt();
  }

  @PutMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void replaceProfessors(@RequestBody @NotEmpty List<@Valid ProfessorRequest> professors) {
    professorService.replaceAll(professors);
  }
}
