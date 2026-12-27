package com.twinfang.sejongcampus.gather.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 같이 할 일의 종류. 이름은 DB에 남으므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum GatherType {
  MEAL("같이 먹기", true),
  TAXI("택시 같이 타기", true),
  PROJECT("프로젝트", false),
  CONTEST("공모전", false),
  STUDY("스터디", false),
  COURSE("강의 팀플", false),
  HOBBY("운동과 취미", true),
  ETC("기타", false);

  private final String label;
  /** 만나는 시각이 정해져 있어 그 시각이 지나면 끝난다. 아니면 deadline은 모집을 마치는 때다 */
  private final boolean meeting;

  /** 찾는 역할마다 인원을 정하는 종류 */
  public boolean hasRoles() {
    return this == PROJECT || this == CONTEST;
  }
}
