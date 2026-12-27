package com.twinfang.sejongcampus.emoticon.application.controller;

import com.twinfang.sejongcampus.emoticon.application.dto.request.EmoticonOrderRequest;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonPackResponse;
import com.twinfang.sejongcampus.emoticon.application.dto.response.EmoticonPackSummaryResponse;
import com.twinfang.sejongcampus.emoticon.application.service.EmoticonService;
import com.twinfang.sejongcampus.emoticon.core.EmoticonPackSort;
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
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class EmoticonController {

  private final EmoticonService emoticonService;

  @GetMapping("/emoticon-packs")
  public PagedModel<EmoticonPackSummaryResponse> getPacks(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "NEW") EmoticonPackSort sort,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(emoticonService.getPacks(memberId(jwt), sort, page, size));
  }

  @GetMapping("/emoticon-packs/{id}")
  public EmoticonPackResponse getPack(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return emoticonService.getPack(memberId(jwt), id);
  }

  /** 채팅에서 쓸 수 있는 묶음과 그림 */
  @GetMapping("/me/emoticon-packs")
  public List<EmoticonPackResponse> getUsable(@AuthenticationPrincipal Jwt jwt) {
    return emoticonService.getUsable(memberId(jwt));
  }

  /** 받은 묶음의 순서를 바꾼다. 기본 묶음은 늘 앞에 있다 */
  @PutMapping("/me/emoticon-packs")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reorder(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody EmoticonOrderRequest request) {
    emoticonService.reorder(memberId(jwt), request.packIds());
  }

  @PutMapping("/me/emoticon-packs/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void receive(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    emoticonService.receive(memberId(jwt), id);
  }

  @DeleteMapping("/me/emoticon-packs/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    emoticonService.remove(memberId(jwt), id);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
