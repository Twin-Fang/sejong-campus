package com.twinfang.sejongcampus.schoolpage.application.controller;

import com.twinfang.sejongcampus.schoolpage.application.dto.request.SchoolPageRequest;
import com.twinfang.sejongcampus.schoolpage.application.dto.response.SchoolPageCollectedResponse;
import com.twinfang.sejongcampus.schoolpage.application.service.SchoolPageService;
import jakarta.validation.Valid;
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
@RequestMapping("/api/internal/school-pages")
@RequiredArgsConstructor
public class InternalSchoolPageController {

  private final SchoolPageService schoolPageService;

  @GetMapping
  public List<SchoolPageCollectedResponse> getCollected() {
    return schoolPageService.getCollected();
  }

  @PutMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void replace(@RequestBody @Valid SchoolPageRequest page) {
    schoolPageService.replace(page);
  }
}
