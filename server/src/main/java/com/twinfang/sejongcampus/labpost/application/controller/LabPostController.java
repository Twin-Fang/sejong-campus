package com.twinfang.sejongcampus.labpost.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.labpost.application.dto.request.LabPostRequest;
import com.twinfang.sejongcampus.labpost.application.dto.response.LabPostResponse;
import com.twinfang.sejongcampus.labpost.application.dto.response.LabPostSummaryResponse;
import com.twinfang.sejongcampus.labpost.application.service.LabPostService;
import com.twinfang.sejongcampus.labpost.core.LabPostType;
import com.twinfang.sejongcampus.labpost.core.LabTarget;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

// 지우기는 커뮤니티 글 지우기를 그대로 쓴다
@RestController
@RequestMapping("/api/lab-posts")
@RequiredArgsConstructor
public class LabPostController {

  private final LabPostService labPostService;

  @GetMapping
  public PagedModel<LabPostSummaryResponse> getPosts(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) @Size(max = 100) String query,
      @RequestParam(required = false) String department,
      @RequestParam(required = false) LabTarget target,
      @RequestParam(required = false) LabPostType type,
      @RequestParam(required = false) String professorKey,
      @RequestParam(defaultValue = "false") boolean openOnly,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(labPostService.getPosts(query, department, target, type, professorKey, openOnly, memberId(jwt), page, size));
  }

  // 글자로는 맞지 않지만 뜻이 비슷한 글을 가까운 순서로 준다. 입력을 멈춘 뒤에 부른다
  @GetMapping("/similar")
  public List<LabPostSummaryResponse> getSimilar(@AuthenticationPrincipal Jwt jwt,
      @RequestParam @Size(max = 100) String query,
      @RequestParam(required = false) String department,
      @RequestParam(required = false) LabTarget target,
      @RequestParam(required = false) LabPostType type,
      @RequestParam(required = false) String professorKey,
      @RequestParam(defaultValue = "false") boolean openOnly) {
    return labPostService.getSimilar(query, department, target, type, professorKey, openOnly, memberId(jwt));
  }

  @GetMapping("/{id}")
  public LabPostResponse getPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return labPostService.getPost(id, memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody LabPostRequest request) {
    return new CreatedResponse(labPostService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody LabPostRequest request) {
    labPostService.update(id, memberId(jwt), request);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
