package com.twinfang.sejongcampus.banner.application.dto.response;

import com.twinfang.sejongcampus.banner.core.BannerArt;
import java.util.UUID;

/** imageUrl이 있으면 그 그림을, 없으면 art의 캐릭터를 보인다 */
public record BannerResponse(UUID id, String smallText, String title, BannerArt art, String imageUrl, String url) {
}
