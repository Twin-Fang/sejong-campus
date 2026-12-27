package com.twinfang.sejongcampus.banner.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.banner.application.dto.request.BannerRequest;
import com.twinfang.sejongcampus.banner.application.dto.response.AdminBannerResponse;
import com.twinfang.sejongcampus.banner.application.dto.response.BannerResponse;
import com.twinfang.sejongcampus.banner.core.BannerPlace;
import com.twinfang.sejongcampus.banner.infrastructure.repository.BannerRepository;
import com.twinfang.sejongcampus.banner.infrastructure.repository.BannerRepository.BannerRow;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
@RequiredArgsConstructor
@Transactional
public class BannerService {

  private final BannerRepository bannerRepository;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<BannerResponse> getRunning(BannerPlace place) {
    List<BannerRow> banners = bannerRepository.findRunning(place);
    Map<UUID, List<FileResponse>> images = findImages(banners);
    return banners.stream().map(it -> toResponse(it, images)).toList();
  }

  public void addImpression(UUID id) {
    bannerRepository.addImpression(id);
  }

  public void addClick(UUID id) {
    bannerRepository.addClick(id);
  }

  @Transactional(readOnly = true)
  public List<AdminBannerResponse> getAll() {
    List<BannerRow> banners = bannerRepository.findAll();
    Map<UUID, List<FileResponse>> images = findImages(banners);
    return banners.stream().map(it -> new AdminBannerResponse(toResponse(it, images), it.places(), it.startsOn(), it.endsOn(), it.takenDownAt(),
        it.impressionCount(), it.clickCount())).toList();
  }

  /** 그림을 함께 받아서, 그림이 없는 채로 학생에게 보이는 때가 없게 한다 */
  public void create(BannerRequest request, MultipartFile image, String admin) {
    if (request.endsOn().isBefore(request.startsOn())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "끝나는 날은 시작하는 날이거나 그 뒤여야 해요.");
    }
    UUID id = bannerRepository.create(request, admin);
    if (image != null) {
      fileService.saveByAdmin(FilePurpose.BANNER_IMAGE, id, image);
    }
    adminActionRepository.insert(admin, AdminActionType.BANNER_CREATE, request.title().strip());
  }

  /** 바로 사라지고 센 횟수는 남는다 */
  public void takeDown(UUID id, String admin) {
    String title = bannerRepository.takeDown(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    adminActionRepository.insert(admin, AdminActionType.BANNER_TAKE_DOWN, title);
  }

  private Map<UUID, List<FileResponse>> findImages(List<BannerRow> banners) {
    return banners.isEmpty() ? Map.of() : fileService.findByTargets(FilePurpose.BANNER_IMAGE, banners.stream().map(BannerRow::id).toList());
  }

  private BannerResponse toResponse(BannerRow banner, Map<UUID, List<FileResponse>> images) {
    List<FileResponse> image = images.getOrDefault(banner.id(), List.of());
    return new BannerResponse(banner.id(), banner.smallText(), banner.title(), banner.art(), image.isEmpty() ? null : image.getFirst().url(),
        banner.url());
  }
}
