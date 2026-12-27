package com.twinfang.sejongcampus.promotion.application.controller;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.application.exception.ErrorResponse;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.promotion.application.dto.request.ReceiverRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.UsedRequest;
import com.twinfang.sejongcampus.promotion.application.dto.response.GifticonResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionEntryResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionsResponse;
import com.twinfang.sejongcampus.promotion.application.service.PrizeService;
import com.twinfang.sejongcampus.promotion.application.service.PromotionDesk;
import com.twinfang.sejongcampus.promotion.application.service.PromotionService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpHeaders;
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

/** 세종캠퍼스가 여는 이벤트. 학생회와 동아리의 행사 신청은 /api/events다 */
@RestController
@RequestMapping("/api/promotions")
@RequiredArgsConstructor
public class PromotionController {

  private final PromotionService promotionService;
  private final PrizeService prizeService;
  private final PromotionDesk promotionDesk;
  private final FileDownload fileDownload;

  @GetMapping
  public PromotionsResponse getPromotions(@AuthenticationPrincipal Jwt jwt) {
    return promotionService.getPromotions(memberId(jwt));
  }

  /** 선착순은 누르기 전에 한 시간 안에 한 번은 불러야 한다. 이때 조건을 채웠는지 확인해 둔다 */
  @GetMapping("/{id}")
  public PromotionResponse getPromotion(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return promotionService.getPromotion(id, memberId(jwt));
  }

  /** 추첨에 응모한다 */
  @PostMapping("/{id}/entries")
  public PromotionEntryResponse apply(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return promotionService.apply(id, memberId(jwt));
  }

  /** 끝나기 전에 응모를 취소한다. 다시 응모할 수 있다 */
  @DeleteMapping("/{id}/entries/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelEntry(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    promotionService.cancelEntry(id, memberId(jwt));
  }

  /** 선착순으로 받는다. 몰릴 때 거절마다 로그를 남기지 않도록 오류를 여기서 바로 답한다 */
  @PostMapping("/{id}/press")
  public ResponseEntity<Object> press(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    try {
      return ResponseEntity.ok(promotionDesk.press(id, memberId(jwt)));
    } catch (CustomException e) {
      HttpStatus status = e.getErrorCode().getHttpStatus();
      ResponseEntity.BodyBuilder builder = ResponseEntity.status(status);
      if (status == HttpStatus.TOO_MANY_REQUESTS || status == HttpStatus.SERVICE_UNAVAILABLE) {
        builder.header(HttpHeaders.RETRY_AFTER, e.getErrorCode() == ErrorCode.ENTRY_TOO_FAST ? "10" : "1");
      }
      return builder.body(ErrorResponse.of(e.getErrorCode()));
    }
  }

  /** 추첨에서 뽑힌 학생이 기프티콘을 받는다 */
  @PostMapping("/{id}/gifticon")
  public ResponseEntity<GifticonResponse> claimGifticon(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(prizeService.claimGifticon(id, memberId(jwt)));
  }

  /** 받은 기프티콘을 다시 본다. 받은 학생에게만 준다 */
  @GetMapping("/{id}/gifticon")
  public ResponseEntity<GifticonResponse> getGifticon(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(prizeService.getGifticon(id, memberId(jwt)));
  }

  @GetMapping("/{id}/gifticon/image")
  public ResponseEntity<Resource> getGifticonImage(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return fileDownload.respond(prizeService.getImage(id, memberId(jwt)), CacheControl.noStore());
  }

  @PutMapping("/{id}/gifticon/used")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setUsed(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @RequestBody UsedRequest request) {
    prizeService.setUsed(id, memberId(jwt), request.used());
  }

  /** 실물 경품을 받을 곳을 적는다 */
  @PutMapping("/{id}/receiver")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void saveReceiver(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReceiverRequest request) {
    prizeService.saveReceiver(id, memberId(jwt), request);
  }

  /** 여는 때 10분 전에 알림을 받는다. 크레딧 이벤트도 받는다 */
  @PutMapping("/{id}/alarm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addAlarm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    promotionService.addAlarm(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/alarm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeAlarm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    promotionService.removeAlarm(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
