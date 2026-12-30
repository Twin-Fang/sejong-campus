package com.twinfang.sejongcampus.adminalert.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.adminalert.application.dto.request.AlertContactRequest;
import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertContactsResponse;
import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertDeliveryResponse;
import com.twinfang.sejongcampus.adminalert.application.service.AlertContactService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/alert-contacts")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.ALERT_CONTACT)
public class AdminAlertContactController {

  private final AlertContactService alertContactService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public AlertContactsResponse getContacts() {
    return alertContactService.getContacts();
  }

  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void create(@Valid @RequestBody AlertContactRequest request, @AuthenticationPrincipal Jwt jwt) {
    alertContactService.create(request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody AlertContactRequest request, @AuthenticationPrincipal Jwt jwt) {
    alertContactService.update(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    alertContactService.delete(id, adminAuthService.displayName(jwt.getSubject()));
  }

  @PostMapping("/{id}/test")
  public AlertDeliveryResponse sendTest(@PathVariable UUID id) {
    return alertContactService.sendTest(id);
  }
}
