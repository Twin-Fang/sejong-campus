package com.twinfang.sejongcampus.campus.application.service;

import com.twinfang.sejongcampus.campus.application.dto.response.CampusFacilityResponse;
import java.util.List;
import java.util.Map;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.CampusPlace;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class CampusFacilityService {

  private static final String FACILITY = "WELFARE";
  // 학교 자료의 건물 이름이 지도와 다른 곳
  private static final Map<String, String> MAP_NAMES = Map.of("학술정보원", "동천관 학술정보원");

  private final SejongPublicData publicData;

  // 라이브러리는 학교에 연결하지 못해도 빈 목록을 주므로, 비어 있으면 다음에 다시 묻는다
  @Cacheable(cacheNames = "campus-facilities", unless = "#result.isEmpty()")
  public List<CampusFacilityResponse> getFacilities() {
    return publicData.campusPlaces().stream()
        .filter(place -> FACILITY.equals(place.getPlaceType()))
        .map(this::toResponse)
        .toList();
  }

  // info는 "학생회관 B1층"처럼 건물 이름과 위치를 띄어 쓴 글이다
  private CampusFacilityResponse toResponse(CampusPlace place) {
    String[] info = text(place.getInfo()).split(" ", 2);
    String phone = text(place.getPhone());
    return new CampusFacilityResponse(text(place.getName()), text(place.getCategory()),
        MAP_NAMES.getOrDefault(info[0], info[0]), info.length > 1 ? info[1] : "", phone.isEmpty() ? null : phone,
        place.getLatitude(), place.getLongitude());
  }

  private static String text(String value) {
    return value == null ? "" : value.strip();
  }
}
