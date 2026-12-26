package com.twinfang.sejongcampus.shop.application.dto.response;

import java.util.List;

public record LivePlacesResponse(List<LivePlaceResponse> places, boolean hasNext) {
}
