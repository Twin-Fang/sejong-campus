package com.twinfang.sejongcampus.studentnews.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsReportRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.response.MyStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.StudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.service.StudentNewsService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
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

/** 학생과 동아리, 단체가 올리는 교내 소식. 올린 학생의 이름이 보여서 로그인한 학생만 본다 */
@RestController
@RequestMapping("/api/student-news")
@RequiredArgsConstructor
public class StudentNewsController {

  private final StudentNewsService studentNewsService;
  private final FileDownload fileDownload;

  @GetMapping
  public List<StudentNewsResponse> getLive(@AuthenticationPrincipal Jwt jwt) {
    return studentNewsService.getLive(memberId(jwt));
  }

  /** 끝난 것도 준다 */
  @GetMapping("/saved")
  public List<StudentNewsResponse> getSaved(@AuthenticationPrincipal Jwt jwt) {
    return studentNewsService.getSaved(memberId(jwt));
  }

  /** 내 이름으로 올린 것과 내가 운영하는 동아리, 맡은 단체의 것 */
  @GetMapping("/mine")
  public List<MyStudentNewsResponse> getMine(@AuthenticationPrincipal Jwt jwt) {
    return studentNewsService.getMine(memberId(jwt));
  }

  @GetMapping("/mine/{id}")
  public MyStudentNewsResponse getMine(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return studentNewsService.getMine(id, memberId(jwt));
  }

  @GetMapping("/{id}")
  public StudentNewsResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return studentNewsService.get(id, memberId(jwt));
  }

  @GetMapping("/{id}/posters/{posterId}")
  public ResponseEntity<Resource> getPoster(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID posterId) {
    return fileDownload.respondRechecked(studentNewsService.getPoster(id, posterId, memberId(jwt)));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody StudentNewsRequest request) {
    return new CreatedResponse(studentNewsService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody StudentNewsRequest request) {
    studentNewsService.update(id, memberId(jwt), request);
  }

  @PutMapping("/{id}/take-down")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void takeDown(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    studentNewsService.takeDown(id, memberId(jwt));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    studentNewsService.delete(id, memberId(jwt));
  }

  @PutMapping("/{id}/save")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    studentNewsService.save(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/save")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unsave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    studentNewsService.unsave(id, memberId(jwt));
  }

  @PutMapping("/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody StudentNewsReportRequest request) {
    studentNewsService.report(id, memberId(jwt), request.reason());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
