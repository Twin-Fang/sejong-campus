package com.twinfang.sejongcampus.gather.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherJoinRequest;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherRequest;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherSelectRequest;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherSummaryResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.TaxiListResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.TaxiPlaceResponse;
import com.twinfang.sejongcampus.gather.application.service.GatherService;
import com.twinfang.sejongcampus.gather.core.GatherType;
import com.twinfang.sejongcampus.gather.core.TaxiPlace;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.Arrays;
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
@RequestMapping("/api/gatherings")
@RequiredArgsConstructor
public class GatherController {

  private final GatherService gatherService;

  /** type이 없으면 모든 종류다. soonFirst면 때가 가까운 순서, 아니면 새 글부터다 */
  @GetMapping
  public PagedModel<GatherSummaryResponse> getItems(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) List<GatherType> type,
      @RequestParam(required = false) @Size(max = 100) String query,
      @RequestParam(defaultValue = "true") boolean openOnly,
      @RequestParam(defaultValue = "false") boolean soonFirst,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(gatherService.getItems(type, query, openOnly, soonFirst, memberId(jwt), page, size));
  }

  @GetMapping("/mine")
  public PagedModel<GatherSummaryResponse> getMine(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(gatherService.getMine(memberId(jwt), page, size));
  }

  @GetMapping("/joined")
  public PagedModel<GatherSummaryResponse> getJoined(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(gatherService.getJoined(memberId(jwt), page, size));
  }

  @GetMapping("/taxi-places")
  public List<TaxiPlaceResponse> getTaxiPlaces() {
    return Arrays.stream(TaxiPlace.values()).map(TaxiPlaceResponse::of).toList();
  }

  /** 도착이 같은 택시와 가까운 택시 */
  @GetMapping("/taxis")
  public TaxiListResponse getTaxis(@AuthenticationPrincipal Jwt jwt, @RequestParam @NotBlank @Size(max = 30) String destination) {
    return gatherService.getTaxis(destination, memberId(jwt));
  }

  @GetMapping("/taxis/similar")
  public List<GatherSummaryResponse> getSimilarTaxis(@AuthenticationPrincipal Jwt jwt, @RequestParam @NotBlank @Size(max = 30) String destination,
      @RequestParam Instant departsAt) {
    return gatherService.getSimilarTaxis(destination, departsAt, memberId(jwt));
  }

  @GetMapping("/{id}")
  public GatherResponse getItem(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return gatherService.getItem(id, memberId(jwt));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody GatherRequest request) {
    return new CreatedResponse(gatherService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GatherRequest request) {
    gatherService.update(id, memberId(jwt), request);
  }

  @PutMapping("/{id}/closed")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void close(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    gatherService.close(id, memberId(jwt));
  }

  @PutMapping("/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void join(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GatherJoinRequest request) {
    gatherService.join(id, memberId(jwt), request);
  }

  @DeleteMapping("/{id}/participation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    gatherService.leave(id, memberId(jwt));
  }

  @PutMapping("/{id}/selection")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void select(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody GatherSelectRequest request) {
    gatherService.select(id, memberId(jwt), request.applicantIds());
  }

  /** 글쓴이가 함께하는 학생을 내보낸다. participantId는 글 하나의 members에 있는 id다 */
  @DeleteMapping("/{id}/members/{participantId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID participantId) {
    gatherService.remove(id, memberId(jwt), participantId);
  }

  /** 내보낸 학생이 이 글에 다시 참여할 수 있게 푼다. removalId는 글 하나의 removedMembers에 있는 id다 */
  @DeleteMapping("/{id}/removals/{removalId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void restore(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable long removalId) {
    gatherService.restore(id, memberId(jwt), removalId);
  }

  /** 함께하는 학생의 단체 채팅방을 열거나 찾는다 */
  @PostMapping("/{id}/chat")
  public CreatedResponse openChat(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return new CreatedResponse(gatherService.openChat(id, memberId(jwt)));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    gatherService.delete(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
