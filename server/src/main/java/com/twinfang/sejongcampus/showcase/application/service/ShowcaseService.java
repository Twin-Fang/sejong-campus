package com.twinfang.sejongcampus.showcase.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseRequest;
import com.twinfang.sejongcampus.showcase.application.dto.response.MyShowcaseResponse;
import com.twinfang.sejongcampus.showcase.application.dto.response.ShowcaseListResponse;
import com.twinfang.sejongcampus.showcase.application.dto.response.ShowcaseListResponse.RunningAd;
import com.twinfang.sejongcampus.showcase.application.dto.response.ShowcaseResponse;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.ShowcaseAd;
import com.twinfang.sejongcampus.showcase.infrastructure.repository.ShowcaseAdRepository;
import com.twinfang.sejongcampus.showcase.infrastructure.repository.ShowcaseRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class ShowcaseService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int MAX_PER_MEMBER = 10;

  private final ShowcaseRepository showcaseRepository;
  private final ShowcaseAdRepository adRepository;
  private final ShowcaseImages showcaseImages;

  @Transactional(readOnly = true)
  public ShowcaseListResponse getShowcases() {
    List<Showcase> approved = showcaseRepository.findByStatusOrderByCreatedAtDescId(ShowcaseStatus.APPROVED);
    Map<UUID, FileResponse> images = showcaseImages.find(approved);
    List<ShowcaseResponse> showcases = approved.stream()
        .map(showcase -> ShowcaseResponse.of(showcase, images.get(showcase.getId()))).toList();
    return new ShowcaseListResponse(pickAd(showcases), showcases);
  }

  @Transactional(readOnly = true)
  public ShowcaseResponse getShowcase(UUID id) {
    return showcaseRepository.findByIdAndStatus(id, ShowcaseStatus.APPROVED)
        .map(showcase -> ShowcaseResponse.of(showcase, showcaseImages.find(showcase)))
        .orElseThrow(this::notFound);
  }

  public void addImpression(UUID adId) {
    adRepository.addImpression(adId, LocalDate.now(SEOUL));
  }

  public void addClick(UUID adId) {
    adRepository.addClick(adId, LocalDate.now(SEOUL));
  }

  @Transactional(readOnly = true)
  public List<MyShowcaseResponse> getMine(UUID memberId) {
    List<Showcase> mine = showcaseRepository.findByMemberIdOrderByCreatedAtDescId(memberId);
    Map<UUID, FileResponse> images = showcaseImages.find(mine);
    return mine.stream().map(showcase -> MyShowcaseResponse.of(showcase, images.get(showcase.getId()))).toList();
  }

  public MyShowcaseResponse create(UUID memberId, ShowcaseRequest request) {
    if (showcaseRepository.countByMemberId(memberId) >= MAX_PER_MEMBER) {
      throw new CustomException(ErrorCode.TOO_MANY_SHOWCASES);
    }
    return saveImage(showcaseRepository.save(new Showcase(memberId, request)), request);
  }

  public MyShowcaseResponse update(UUID id, UUID memberId, ShowcaseRequest request) {
    Showcase showcase = showcaseRepository.findForUpdateByIdAndMemberId(id, memberId).orElseThrow(this::notFound);
    showcase.update(request);
    return saveImage(showcase, request);
  }

  public void delete(UUID id, UUID memberId) {
    Showcase showcase = showcaseRepository.findByIdAndMemberId(id, memberId).orElseThrow(this::notFound);
    showcaseImages.delete(showcase);
    showcaseRepository.delete(showcase);
  }

  // 같은 기간에 광고가 여럿이면 볼 때마다 하나를 골라 고르게 보여 준다
  private RunningAd pickAd(List<ShowcaseResponse> showcases) {
    List<ShowcaseAd> ads = adRepository.findRunning(LocalDate.now(SEOUL));
    if (ads.isEmpty()) {
      return null;
    }
    ShowcaseAd ad = ads.get(ThreadLocalRandom.current().nextInt(ads.size()));
    return showcases.stream().filter(showcase -> showcase.id().equals(ad.getShowcaseId())).findFirst()
        .map(showcase -> new RunningAd(ad.getId(), showcase)).orElse(null);
  }

  private MyShowcaseResponse saveImage(Showcase showcase, ShowcaseRequest request) {
    showcaseImages.replace(showcase, request.imageFileId());
    return MyShowcaseResponse.of(showcase, showcaseImages.find(showcase));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
