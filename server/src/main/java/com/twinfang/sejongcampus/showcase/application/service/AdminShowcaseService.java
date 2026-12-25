package com.twinfang.sejongcampus.showcase.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseAdRequest;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseStatusRequest;
import com.twinfang.sejongcampus.showcase.application.dto.response.AdminShowcaseResponse;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.ShowcaseAd;
import com.twinfang.sejongcampus.showcase.infrastructure.repository.ShowcaseAdRepository;
import com.twinfang.sejongcampus.showcase.infrastructure.repository.ShowcaseRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminShowcaseService {

  private final ShowcaseRepository showcaseRepository;
  private final ShowcaseAdRepository adRepository;
  private final ShowcaseImages showcaseImages;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<AdminShowcaseResponse> getShowcases(ShowcaseStatus status, int page, int size) {
    Page<Showcase> showcases = showcaseRepository.findByStatusOrderByCreatedAtDescId(status, PageRequest.of(page, size));
    return withImagesAndAds(showcases, showcaseImages.find(showcases.getContent()));
  }

  @Transactional(readOnly = true)
  public Page<AdminShowcaseResponse> getDeleted(int page, int size) {
    Page<Showcase> showcases = showcaseRepository.findDeleted(PageRequest.of(page, size));
    return withImagesAndAds(showcases, showcaseImages.findKept(showcases.getContent()));
  }

  private Page<AdminShowcaseResponse> withImagesAndAds(Page<Showcase> showcases, Map<UUID, FileResponse> images) {
    Map<UUID, List<ShowcaseAd>> ads = adRepository.findByShowcaseIdInOrderByStartsOnDesc(showcases.map(Showcase::getId).toList())
        .stream().collect(Collectors.groupingBy(ShowcaseAd::getShowcaseId));
    return showcases.map(showcase -> AdminShowcaseResponse.of(showcase, images.get(showcase.getId()),
        ads.getOrDefault(showcase.getId(), List.of())));
  }

  public AdminShowcaseResponse changeStatus(UUID id, ShowcaseStatusRequest request, String adminName) {
    Showcase showcase = showcaseRepository.findById(id).orElseThrow(this::notFound);
    if (showcase.getVersion() != request.version()) {
      throw new CustomException(ErrorCode.SHOWCASE_CHANGED);
    }
    showcase.handle(request.status(), request.rejectReason(), adminName);
    showcaseRepository.flush();
    notifyResult(showcase);
    return AdminShowcaseResponse.of(showcase, showcaseImages.find(showcase),
        adRepository.findByShowcaseIdInOrderByStartsOnDesc(List.of(id)));
  }

  public AdminShowcaseResponse.Ad createAd(UUID showcaseId, ShowcaseAdRequest request, String adminName) {
    if (!showcaseRepository.existsById(showcaseId)) {
      throw notFound();
    }
    return AdminShowcaseResponse.Ad.from(adRepository.save(new ShowcaseAd(showcaseId, request.startsOn(), request.endsOn(), adminName)));
  }

  public AdminShowcaseResponse.Ad updateAd(UUID adId, ShowcaseAdRequest request) {
    ShowcaseAd ad = adRepository.findById(adId).orElseThrow(this::notFound);
    ad.changePeriod(request.startsOn(), request.endsOn());
    return AdminShowcaseResponse.Ad.from(ad);
  }

  public void deleteAd(UUID adId) {
    adRepository.delete(adRepository.findById(adId).orElseThrow(this::notFound));
  }

  // 숨긴 것은 관리자의 조치라 알리지 않는다. 고쳐서 다시 신청할 수 있어 버전마다 알린다
  private void notifyResult(Showcase showcase) {
    boolean approved = showcase.getStatus() == ShowcaseStatus.APPROVED;
    if (showcase.getMemberId() == null || (!approved && showcase.getStatus() != ShowcaseStatus.REJECTED)) {
      return;
    }
    eventPublisher.publishEvent(new NotificationRequested(showcase.getMemberId(), NotificationKind.SHOWCASE_APPLICATION,
        "SHOWCASE:" + showcase.getId() + ":" + showcase.getVersion(),
        approved ? showcase.getName() + " 소개를 공개했어요" : showcase.getName() + " 신청을 돌려보냈어요",
        approved ? "이제 학생들이 볼 수 있어요." : showcase.getRejectReason(), "/services/mine"));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
