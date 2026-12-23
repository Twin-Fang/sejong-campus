package com.twinfang.sejongcampus.community.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.community.application.dto.request.BoardHiddenRequest;
import com.twinfang.sejongcampus.community.application.dto.request.BoardOrderRequest;
import com.twinfang.sejongcampus.community.application.dto.request.BoardRequest;
import com.twinfang.sejongcampus.community.application.dto.request.ReportHandleRequest;
import com.twinfang.sejongcampus.community.application.dto.request.RestrictionRequest;
import com.twinfang.sejongcampus.community.application.dto.response.AdminBoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.RestrictionResponse;
import com.twinfang.sejongcampus.community.application.service.AdminCommunityService;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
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
@RequestMapping("/api/admin/community")
@RequiredArgsConstructor
public class AdminCommunityController {

  private final AdminCommunityService adminCommunityService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/boards")
  public List<AdminBoardResponse> getBoards() {
    return adminCommunityService.getBoards();
  }

  @PostMapping("/boards")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse createBoard(@Valid @RequestBody BoardRequest request) {
    return new CreatedResponse(adminCommunityService.createBoard(request));
  }

  @PutMapping("/boards/order")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reorderBoards(@Valid @RequestBody BoardOrderRequest request) {
    adminCommunityService.reorderBoards(request.boardIds());
  }

  @PutMapping("/boards/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateBoard(@PathVariable UUID id, @Valid @RequestBody BoardRequest request) {
    adminCommunityService.updateBoard(id, request);
  }

  @PutMapping("/boards/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setBoardHidden(@PathVariable UUID id, @Valid @RequestBody BoardHiddenRequest request) {
    adminCommunityService.setBoardHidden(id, request.hidden());
  }

  @DeleteMapping("/boards/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteBoard(@PathVariable UUID id) {
    adminCommunityService.deleteBoard(id);
  }

  @GetMapping("/reports")
  public PagedModel<ReportedContentResponse> getReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminCommunityService.getReports(open, page, size));
  }

  // target은 POST나 COMMENT이고 id는 그 글이나 댓글의 ID다
  @PutMapping("/reports/{target}/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleReport(@PathVariable CommunityTarget target, @PathVariable UUID id,
      @Valid @RequestBody ReportHandleRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminCommunityService.handleReport(target, id, request.action(), adminName(jwt));
  }

  @PostMapping("/reports/{target}/{id}/restriction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void restrictAuthor(@PathVariable CommunityTarget target, @PathVariable UUID id,
      @Valid @RequestBody RestrictionRequest request, @AuthenticationPrincipal Jwt jwt) {
    adminCommunityService.restrictAuthor(target, id, request.days(), adminName(jwt));
  }

  @GetMapping("/restrictions")
  public List<RestrictionResponse> getRestrictions() {
    return adminCommunityService.getRestrictions();
  }

  @DeleteMapping("/restrictions/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void liftRestriction(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    adminCommunityService.liftRestriction(id, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
