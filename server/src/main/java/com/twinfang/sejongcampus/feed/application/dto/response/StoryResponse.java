package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.feed.core.FeedAudience;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 내 스토리는 늘 seen이다. liked는 내가 하트를 눌렀는지다 */
public record StoryResponse(UUID id, FeedPhotoResponse photo, String content, FeedAudience audience, boolean seen, Instant createdAt, Instant expiresAt,
    UploaderResponse uploader, boolean liked, List<StoryStickerResponse> stickers) {

  public static final Duration LIFETIME = Duration.ofDays(1);

  public StoryResponse with(FeedPhotoResponse photo, List<StoryStickerResponse> stickers) {
    return new StoryResponse(id, photo, content, audience, seen, createdAt, expiresAt, uploader, liked, stickers);
  }
}
