package com.twinfang.sejongcampus.notice.core;

import java.util.Set;

// 학교 밖 공모전 사이트의 출처 이름. worker/app/contests.py의 SITES와 같아야 한다
public final class ExternalSources {

  public static final Set<String> NAMES = Set.of("링커리어", "데이콘");

  private ExternalSources() {
  }
}
