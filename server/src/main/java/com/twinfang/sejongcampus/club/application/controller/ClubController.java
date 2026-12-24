package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubSummaryResponse;
import com.twinfang.sejongcampus.club.application.service.ClubService;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/clubs")
@RequiredArgsConstructor
public class ClubController {

  private final ClubService clubService;

  @GetMapping
  public List<ClubSummaryResponse> getClubs() {
    return clubService.getClubs();
  }

  @GetMapping("/{id}")
  public ClubResponse getClub(@PathVariable UUID id) {
    return clubService.getClub(id);
  }
}
