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
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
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

  @Transactional(readOnly = true)
  public Page<AdminShowcaseResponse> getShowcases(ShowcaseStatus status, int page, int size) {
    Page<Showcase> showcases = showcaseRepository.findByStatusOrderByCreatedAtDescId(status, PageRequest.of(page, size));
    Map<UUID, List<ShowcaseAd>> ads = adRepository.findByShowcaseIdInOrderByStartsOnDesc(showcases.map(Showcase::getId).toList())
        .stream().collect(Collectors.groupingBy(ShowcaseAd::getShowcaseId));
    Map<UUID, FileResponse> images = showcaseImages.find(showcases.getContent());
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

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
