package com.twinfang.sejongcampus.feed.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 스토리에 얹는 눌러서 답하는 스티커. 이름은 저장하고 앱에 보내므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum StickerType {
  MENTION(10),
  LINK(3),
  POLL(1),
  QUESTION(1),
  REACTION(1),
  SLIDER(1);

  /** 한 스토리에 얹을 수 있는 수 */
  private final int limit;

  /** 답을 하나의 값으로 받는지. 질문은 글로 받는다 */
  public boolean isVoted() {
    return this == POLL || this == REACTION || this == SLIDER;
  }
}
