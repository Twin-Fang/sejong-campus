package com.twinfang.sejongcampus.banner.application.controller;

import com.twinfang.sejongcampus.banner.application.dto.response.BannerResponse;
import com.twinfang.sejongcampus.banner.application.service.BannerService;
import com.twinfang.sejongcampus.banner.core.BannerPlace;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 홈은 로그인하지 않아도 보여서 모두 공개한다. 누가 보고 눌렀는지는 받지 않는다 */
@RestController
@RequestMapping("/api/banners")
@RequiredArgsConstructor
public class BannerController {

  private final BannerService bannerService;

  @GetMapping
  public List<BannerResponse> getBanners(@RequestParam BannerPlace place) {
    return bannerService.getRunning(place);
  }

  @PostMapping("/{id}/impressions")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addImpression(@PathVariable UUID id) {
    bannerService.addImpression(id);
  }

  @PostMapping("/{id}/clicks")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addClick(@PathVariable UUID id) {
    bannerService.addClick(id);
  }
}
