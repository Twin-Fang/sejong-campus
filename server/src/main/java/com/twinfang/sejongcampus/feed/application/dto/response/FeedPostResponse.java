package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.feed.core.FeedAudience;
import com.twinfang.sejongcampus.feed.core.FeedRatio;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record FeedPostResponse(UUID id, FeedMemberResponse author, String content, FeedRatio ratio, FeedAudience audience, List<FeedPhotoResponse> photos,
    boolean mine, boolean liked, boolean saved, int likeCount, int commentCount, Instant createdAt, UploaderResponse uploader) {

  public FeedPostResponse withPhotos(List<FeedPhotoResponse> photos) {
    return new FeedPostResponse(id, author, content, ratio, audience, photos, mine, liked, saved, likeCount, commentCount, createdAt, uploader);
  }
}
