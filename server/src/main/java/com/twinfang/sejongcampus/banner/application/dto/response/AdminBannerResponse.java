package com.twinfang.sejongcampus.banner.application.dto.response;

import com.twinfang.sejongcampus.banner.core.BannerPlace;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public record AdminBannerResponse(BannerResponse banner, List<BannerPlace> places, LocalDate startsOn, LocalDate endsOn, Instant takenDownAt,
    long impressionCount, long clickCount) {
}
