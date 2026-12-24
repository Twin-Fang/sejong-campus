package com.twinfang.sejongcampus.cafeteria.application.service;

import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse;
import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse.Menu;
import java.util.List;
import java.util.Map;
import java.util.stream.Stream;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.CafeteriaMenuItem;
import kr.suhsaechan.sejongpeia.publicdata.model.CafeteriaPlace;
import kr.suhsaechan.sejongpeia.publicdata.model.DormitoryMenuDay;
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
  // 위치는 https://happydorm.sejong.ac.kr/20/2040.do, 이용시간은 https://happydorm.sejong.ac.kr/60/6050.do 의 값이다(2026-12-24 확인)
  // 이용시간은 평일과 주말·공휴일이 같고 방학을 따로 적지 않아 학기중과 방학중에 같이 쓴다
  private static final String DORMITORY_HOURS = "조식 08:00~09:00, 중식 11:30~13:30, 석식 17:30~19:00 (주말·공휴일 같음)";

  private final SejongPublicData publicData;

  @Cacheable(cacheNames = "cafeterias", sync = true)
  public List<CafeteriaResponse> getCafeterias() {
    return Stream.concat(publicData.cafeteriaPlaces().stream().map(this::toResponse),
        Stream.of(BIG_BEAR, getDormitory())).toList();
  }

  // 식단을 받지 못하면 빈 목록이 와서 위치와 이용시간만 나간다
  private CafeteriaResponse getDormitory() {
    return new CafeteriaResponse("행복기숙사 식당", "새날관", "B1층", DORMITORY_HOURS, DORMITORY_HOURS,
        publicData.dormitoryMenu().stream().flatMap(this::toMenus).toList());
  }

  // 기숙사 식단에는 가격이 없어 빈 글자로 둔다
  private Stream<Menu> toMenus(DormitoryMenuDay day) {
    return Stream.of(new Menu(day.getDate(), "조식", day.getBreakfast(), ""),
            new Menu(day.getDate(), "중식", day.getLunch(), ""), new Menu(day.getDate(), "석식", day.getDinner(), ""))
        .filter(menu -> blankToNull(menu.name()) != null);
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
