package com.twinfang.sejongcampus.feed.core;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.Instant;
import java.time.format.DateTimeParseException;
import java.util.UUID;

/** 목록에서 마지막으로 준 글의 자리. 받는 쪽은 뜻을 모르고 그대로 돌려준다 */
public record FeedCursor(Instant at, UUID id) {

  public static FeedCursor parse(String text) {
    if (text == null) {
      return null;
    }
    try {
      String[] parts = text.split("_", 2);
      return new FeedCursor(Instant.parse(parts[0]), UUID.fromString(parts[1]));
    } catch (DateTimeParseException | IllegalArgumentException | ArrayIndexOutOfBoundsException e) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
  }

  @Override
  public String toString() {
    return at + "_" + id;
  }
}
