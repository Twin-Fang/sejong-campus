package com.twinfang.sejongcampus.cafeteria.application.controller;

import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse;
import com.twinfang.sejongcampus.cafeteria.application.service.CafeteriaService;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

// /api/campus 아래라 로그인 없이 볼 수 있다
@RestController
@RequestMapping("/api/campus/cafeterias")
@RequiredArgsConstructor
public class CafeteriaController {

  private final CafeteriaService cafeteriaService;

  @GetMapping
  public List<CafeteriaResponse> getCafeterias() {
    return cafeteriaService.getCafeterias();
  }
}
