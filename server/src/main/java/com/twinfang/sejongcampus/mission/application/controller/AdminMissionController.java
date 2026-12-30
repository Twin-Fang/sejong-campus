package com.twinfang.sejongcampus.mission.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.mission.application.dto.AdminMissionEventResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionEventRequest;
import com.twinfang.sejongcampus.mission.application.service.AdminMissionService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/missions/events")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.MISSION)
public class AdminMissionController {

  private final AdminMissionService missionService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<AdminMissionEventResponse> getEvents() {
    return missionService.getEvents();
  }

  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void create(@Valid @RequestBody MissionEventRequest request, @AuthenticationPrincipal Jwt jwt) {
    missionService.create(request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody MissionEventRequest request, @AuthenticationPrincipal Jwt jwt) {
    missionService.update(id, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
