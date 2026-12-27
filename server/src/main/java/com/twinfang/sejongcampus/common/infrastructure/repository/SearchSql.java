package com.twinfang.sejongcampus.common.infrastructure.repository;

/** 검색어가 든 행을 고르는 조건. 쓰는 SQL에 SearchQuery.patternArray()를 :patterns로 넣어야 한다. 앞뒤에 빈칸이 있다 */
public final class SearchSql {

  private SearchSql() {
  }

  public static String matches(String... columns) {
    return " (cardinality(CAST(:patterns AS text[])) = 0 OR search_text(concat_ws('|', " + String.join(", ", columns)
        + ")) ~ ALL (CAST(:patterns AS text[]))) ";
  }
}
