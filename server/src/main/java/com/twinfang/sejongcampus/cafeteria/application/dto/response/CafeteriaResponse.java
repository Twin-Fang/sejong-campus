package com.twinfang.sejongcampus.cafeteria.application.dto.response;

import java.util.List;

// 응답 모양은 web/lib/api.ts의 Cafeteria와 같다. building은 지도의 건물 이름과 같다
public record CafeteriaResponse(String name, String building, String floor, String semesterHours, String vacationHours,
    List<Menu> menus) {

  // date와 meal은 날마다 바뀌는 식단에만 있고, 늘 파는 메뉴는 null이다
  public record Menu(String date, String meal, String name, String price) {
  }
}
