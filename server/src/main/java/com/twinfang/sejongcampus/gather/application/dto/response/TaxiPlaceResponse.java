package com.twinfang.sejongcampus.gather.application.dto.response;

import com.twinfang.sejongcampus.gather.core.TaxiPlace;

/** campus면 학교에서 떠날 때 고르는 곳이다 */
public record TaxiPlaceResponse(String name, boolean campus) {

  public static TaxiPlaceResponse of(TaxiPlace place) {
    return new TaxiPlaceResponse(place.getLabel(), place.isCampus());
  }
}
