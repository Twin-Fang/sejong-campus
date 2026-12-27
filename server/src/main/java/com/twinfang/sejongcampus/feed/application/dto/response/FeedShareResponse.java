package com.twinfang.sejongcampus.feed.application.dto.response;

import java.util.List;
import java.util.UUID;

/** 고른 곳마다의 결과. 한 곳에 보내지 못해도 나머지에는 보낸다 */
public record FeedShareResponse(List<Result> results) {

  /** friendId는 친구를 골랐을 때만 있다. 보내지 못했으면 sent가 false이고 message가 까닭이다. 친구의 방을 열지 못했으면 roomId는 null이다 */
  public record Result(UUID roomId, UUID friendId, boolean sent, String message) {
  }
}
