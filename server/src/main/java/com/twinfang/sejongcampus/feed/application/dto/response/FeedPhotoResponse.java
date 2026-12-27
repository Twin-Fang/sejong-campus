package com.twinfang.sejongcampus.feed.application.dto.response;

import java.util.UUID;

/** path는 볼 수 있는 학생만 받는 서버의 사진 주소다 */
public record FeedPhotoResponse(UUID id, String path) {

  public static FeedPhotoResponse ofPost(UUID postId, UUID photoId) {
    return new FeedPhotoResponse(photoId, "/api/feed/posts/" + postId + "/photos/" + photoId);
  }

  public static FeedPhotoResponse ofStory(UUID storyId, UUID photoId) {
    return new FeedPhotoResponse(photoId, "/api/stories/" + storyId + "/photos/" + photoId);
  }
}
