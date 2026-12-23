package com.twinfang.sejongcampus.graduate.application.controller;

import com.twinfang.sejongcampus.graduate.application.dto.request.GraduateSchoolSaveRequest;
import com.twinfang.sejongcampus.graduate.application.dto.response.GraduateSchoolCheckResponse;
import com.twinfang.sejongcampus.graduate.application.service.GraduateSchoolService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/internal/graduate-schools")
@RequiredArgsConstructor
public class InternalGraduateSchoolController {

  private final GraduateSchoolService graduateSchoolService;

  @GetMapping
  public List<GraduateSchoolCheckResponse> getChecks() {
    return graduateSchoolService.getChecks();
  }

  @PutMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@RequestParam String name, @RequestBody @Valid GraduateSchoolSaveRequest request) {
    graduateSchoolService.save(name, request);
  }
}
