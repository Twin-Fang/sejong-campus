package com.twinfang.sejongcampus.chat.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 채팅으로 보낼 수 있는 것. content는 카드를 모르는 화면(이전 앱, 방 목록, 관리자)에서 보이는 글이다 */
@Getter
@RequiredArgsConstructor
public enum ChatShareType {
  FEED_POST("게시물을 보냈어요"),
  STORY("스토리를 보냈어요");

  private final String content;
}
