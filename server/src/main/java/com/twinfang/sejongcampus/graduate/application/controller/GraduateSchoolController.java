package com.twinfang.sejongcampus.graduate.application.controller;

import com.twinfang.sejongcampus.graduate.application.dto.response.GraduateSchoolResponse;
import com.twinfang.sejongcampus.graduate.application.service.GraduateSchoolService;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

// /api/campus 아래라 로그인 없이 볼 수 있다
@RestController
@RequestMapping("/api/campus/graduate-schools")
@RequiredArgsConstructor
public class GraduateSchoolController {

  private final GraduateSchoolService graduateSchoolService;

  @GetMapping
  public List<GraduateSchoolResponse> getSchools() {
    return graduateSchoolService.getSchools();
  }

  @GetMapping("/notices")
  public List<NoticeSummaryResponse> getNotices(@RequestParam String name) {
    return graduateSchoolService.getNotices(name);
  }
}
