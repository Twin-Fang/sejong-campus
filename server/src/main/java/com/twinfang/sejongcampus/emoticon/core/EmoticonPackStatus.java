package com.twinfang.sejongcampus.emoticon.core;

import java.util.Arrays;
import java.util.List;
import java.util.function.Predicate;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * 묶음의 상태와, 상태마다 할 수 있는 일. 내리거나 막은 뒤의 규칙이 정해지면(#980) 이 표를 바꾼다.
 * receivable은 새로 받을 수 있는지, usable은 받은 학생이 보낼 수 있는지, shown은 보낸 메시지에 그림이 보이는지다
 */
@Getter
@RequiredArgsConstructor
public enum EmoticonPackStatus {
  PENDING(false, false, false),
  REJECTED(false, false, false),
  APPROVED(true, true, true),
  /** 만든 학생이나 관리자가 내렸다 */
  CLOSED(false, true, true),
  /** 관리자가 완전히 막았다 */
  BLOCKED(false, false, false);

  private final boolean receivable;
  private final boolean usable;
  private final boolean shown;

  public static List<EmoticonPackStatus> where(Predicate<EmoticonPackStatus> condition) {
    return Arrays.stream(values()).filter(condition).toList();
  }
}
