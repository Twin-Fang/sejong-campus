package com.twinfang.sejongcampus.cafeteria.application.service;

import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse;
import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse.Menu;
import java.util.List;
import java.util.Map;
import java.util.stream.Stream;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.CafeteriaMenuItem;
import kr.suhsaechan.sejongpeia.publicdata.model.CafeteriaPlace;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class CafeteriaService {

  private record Hours(String semester, String vacation) {
  }

  // 영업시간은 메뉴 자료에 없어 학교 식당안내 페이지(최종수정 2025-05-30)의 값을 옮겼다
  // https://www.sejong.ac.kr/kor/unilife/cafeteria-info.do
  // 학생회관 값은 페이지에 '산들푸드'로 적혀 있다. 학생회관 B1층 가게들에 같이 적용한다
  private static final Map<String, Hours> HOURS = Map.of(
      "군자관", new Hours("평일 10:30~18:30, 주말·공휴일 휴무", "평일 10:30~18:30, 주말·공휴일 휴무"),
      "학생회관", new Hours("평일 10:30~19:00 (15:00~16:30 쉼), 주말·공휴일 휴무",
          "평일 11:00~18:30 (15:30~16:30 쉼), 주말·공휴일 휴무"),
      "진관홀", new Hours("평일 09:00~19:00, 주말·공휴일 휴무", "평일 09:00~15:30, 주말·공휴일 휴무"));
  private static final Hours UNKNOWN = new Hours("학교 식당안내에서 확인해 주세요", "학교 식당안내에서 확인해 주세요");
  // 빅베어는 메뉴 자료가 없어 영업시간만 안다
  private static final CafeteriaResponse BIG_BEAR = new CafeteriaResponse("빅베어레스토랑", "대양AI센터", "2층",
      "11:30~21:00, 설·추석만 휴무", "11:30~21:00, 설·추석만 휴무", List.of());

  private final SejongPublicData publicData;

  @Cacheable(cacheNames = "cafeterias", sync = true)
  public List<CafeteriaResponse> getCafeterias() {
    return Stream.concat(publicData.cafeteriaPlaces().stream().map(this::toResponse), Stream.of(BIG_BEAR)).toList();
  }

  private CafeteriaResponse toResponse(CafeteriaPlace place) {
    Hours hours = HOURS.getOrDefault(place.getBuildingName(), UNKNOWN);
    return new CafeteriaResponse(place.getPlaceName(), place.getBuildingName(), place.getLocation(), hours.semester(),
        hours.vacation(), publicData.cafeteriaMenu(place.getPlaceId()).stream().map(this::toMenu).toList());
  }

  private Menu toMenu(CafeteriaMenuItem item) {
    return new Menu(blankToNull(item.getDate()), blankToNull(item.getMealName()), item.getMenuName(), item.getPrice());
  }

  private static String blankToNull(String value) {
    return value == null || value.isBlank() ? null : value;
  }
}
