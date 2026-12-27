package com.twinfang.sejongcampus.gather.core;

import java.util.Arrays;
import java.util.Optional;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * 택시로 자주 가는 곳. 가까운 곳인지는 여기 있는 곳끼리만 견준다. 좌표는 OpenStreetMap에서 확인했다(#987).
 * 후문은 이름 붙은 자료가 없어 가장 가까운 학교 안의 점을 쓴다. campus는 학교에서 떠날 때 고르는 곳이다
 */
@Getter
@RequiredArgsConstructor
public enum TaxiPlace {
  DONGSEOUL_TERMINAL("동서울터미널", false, 37.5346059, 127.0942491),
  KONKUK_STATION("건대입구역", false, 37.5399932, 127.0706133),
  EXPRESS_TERMINAL("고속버스터미널", false, 37.5062247, 127.0079945),
  CHEONGNYANGNI_STATION("청량리역", false, 37.5805961, 127.0482573),
  SEOUL_STATION("서울역", false, 37.5554175, 126.9725862),
  GIMPO_AIRPORT("김포공항", false, 37.5590110, 126.7942403),
  INCHEON_AIRPORT("인천공항", false, 37.4495715, 126.4521194),
  FRONT_GATE("세종대 정문", true, 37.5491107, 127.0750012),
  BACK_GATE("세종대 후문", true, 37.5523720, 127.0735397),
  CHILDRENS_PARK_STATION("어린이대공원역", true, 37.5473397, 127.0741205),
  GUNJA_STATION("군자역", true, 37.5570888, 127.0794562);

  private static final int NEARBY_METERS = 5000;
  private static final double EARTH_RADIUS_METERS = 6_371_000;

  private final String label;
  private final boolean campus;
  private final double latitude;
  private final double longitude;

  public static Optional<TaxiPlace> find(String label) {
    return Arrays.stream(values()).filter(place -> place.label.equals(label)).findFirst();
  }

  public boolean isNear(TaxiPlace other) {
    return this != other && distanceTo(other) <= NEARBY_METERS;
  }

  /** 두 곳 사이의 직선거리(미터) */
  public int distanceTo(TaxiPlace other) {
    double latitudeGap = Math.sin(Math.toRadians(other.latitude - latitude) / 2);
    double longitudeGap = Math.sin(Math.toRadians(other.longitude - longitude) / 2);
    double haversine = latitudeGap * latitudeGap
        + Math.cos(Math.toRadians(latitude)) * Math.cos(Math.toRadians(other.latitude)) * longitudeGap * longitudeGap;
    return (int) Math.round(2 * EARTH_RADIUS_METERS * Math.asin(Math.sqrt(haversine)));
  }
}
