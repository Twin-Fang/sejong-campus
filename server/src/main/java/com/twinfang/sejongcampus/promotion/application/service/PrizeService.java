package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.promotion.application.dto.request.ReceiverRequest;
import com.twinfang.sejongcampus.promotion.application.dto.response.GifticonResponse;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.GifticonRepository.GifticonRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.GifticonRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 뽑힌 학생이 경품을 받는 일. 받은 학생이 아니면 어떤 주소로도 기프티콘을 볼 수 없다 */
@Service
@RequiredArgsConstructor
public class PrizeService {

  private final PromotionWriter writer;
  private final PromotionWinnerRepository winnerRepository;
  private final GifticonRepository gifticonRepository;
  private final PrizeSecrets prizeSecrets;
  private final FileService fileService;

  public GifticonResponse claimGifticon(UUID promotionId, UUID memberId) {
    writer.claimGifticon(promotionId, memberId);
    return getGifticon(promotionId, memberId);
  }

  public GifticonResponse getGifticon(UUID promotionId, UUID memberId) {
    WinnerRow winner = requireReceived(promotionId, memberId);
    GifticonRow gifticon = gifticonRepository.find(winner.gifticonId()).orElseThrow(this::notFound);
    if (gifticon.erasedAt() != null) {
      throw new CustomException(ErrorCode.PROMOTION_GIFTICON_ERASED);
    }
    String code = gifticon.codeEncrypted() == null ? null : prizeSecrets.decryptCode(gifticon.id(), gifticon.codeEncrypted());
    return new GifticonResponse(winner.prizeName(), code, code == null, winner.usePlace(), winner.useUntil(), winner.usedAt() != null);
  }

  public StoredFile getImage(UUID promotionId, UUID memberId) {
    UUID gifticonId = requireReceived(promotionId, memberId).gifticonId();
    UUID fileId = fileService.findByTargets(FilePurpose.GIFTICON_IMAGE, List.of(gifticonId)).getOrDefault(gifticonId, List.of()).stream()
        .findFirst().orElseThrow(this::notFound).id();
    return fileService.getAttached(FilePurpose.GIFTICON_IMAGE, gifticonId, fileId);
  }

  public void setUsed(UUID promotionId, UUID memberId, boolean used) {
    winnerRepository.setUsed(requireReceived(promotionId, memberId).id(), used);
  }

  public void saveReceiver(UUID promotionId, UUID memberId, ReceiverRequest receiver) {
    writer.saveReceiver(promotionId, memberId, receiver);
  }

  private WinnerRow requireReceived(UUID promotionId, UUID memberId) {
    return winnerRepository.findMine(promotionId, memberId).filter(it -> it.gifticonId() != null && it.canceledAt() == null)
        .orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
