package com.twinfang.sejongcampus.game.core;

import java.time.Duration;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** capacity는 한 방에 들어올 수 있는 사람 수, spinning은 화면에서 결과가 나올 때까지 움직이는 시간이다 */
@Getter
@RequiredArgsConstructor
public enum GameType {
  LUNCH("점심 메뉴 추천", 30, Duration.ofMillis(3000)),
  LADDER("사다리 타기", 8, Duration.ofMillis(3900)),
  WHEEL("룰렛", 30, Duration.ofMillis(4600));

  private final String label;
  private final int capacity;
  private final Duration spinning;
}
