package com.twinfang.sejongcampus.event.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.event.application.dto.request.EntryGroupManagerRequest;
import com.twinfang.sejongcampus.event.application.dto.request.EntryGroupRequest;
import com.twinfang.sejongcampus.event.application.dto.response.EntryGroupResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventStatusResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.application.service.AdminEventService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/events")
@RequiredArgsConstructor
public class AdminEventController {

  private final AdminEventService adminEventService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/groups")
  public List<EntryGroupResponse> getGroups() {
    return adminEventService.getGroups();
  }

  @PostMapping("/groups")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse createGroup(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody EntryGroupRequest request) {
    return new CreatedResponse(adminEventService.createGroup(request.name(), adminName(jwt)));
  }

  @PutMapping("/groups/{groupId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void renameGroup(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID groupId, @Valid @RequestBody EntryGroupRequest request) {
    adminEventService.renameGroup(groupId, request.name(), adminName(jwt));
  }

  @PostMapping("/groups/{groupId}/managers")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addManager(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID groupId, @Valid @RequestBody EntryGroupManagerRequest request) {
    adminEventService.addManager(groupId, request.studentId(), adminName(jwt));
  }

  @DeleteMapping("/groups/{groupId}/managers/{memberId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeManager(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID groupId, @PathVariable UUID memberId) {
    adminEventService.removeManager(groupId, memberId, adminName(jwt));
  }

  @GetMapping
  public PagedModel<EventSummaryResponse> getEvents(@RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminEventService.getEvents(page, size));
  }

  @GetMapping("/{id}/status")
  public EventStatusResponse getStatus(@PathVariable UUID id) {
    return adminEventService.getStatus(id);
  }

  @PostMapping("/{id}/cancel")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    adminEventService.cancelEvent(id, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
