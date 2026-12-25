package com.twinfang.sejongcampus.common.core;

import java.util.List;
import java.util.function.Predicate;
import java.util.regex.Pattern;

/**
 * 검색어를 낱말마다 정규식 하나로 바꾼 것. 글에 모든 정규식이 있어야 맞는다.
 * literals는 적은 글자 그대로만, patterns는 과목 별칭까지 찾는다. 검색어가 비어 있으면 둘 다 비어 있어 모든 글이 맞는다.
 */
public record SearchQuery(List<String> literals, List<String> patterns) {

  // 기호만 적은 검색어는 모든 글이 아니라 아무 글과도 맞지 않아야 한다. normalize한 글에는 이어진 빈칸이 없다
  public static final SearchQuery NOTHING = new SearchQuery(List.of("  "), List.of("  "));

  // SearchSql의 :patterns에 넣는다
  public String[] patternArray() {
    return patterns.toArray(String[]::new);
  }

  // SearchText.normalize로 바꾼 글을 넣는다
  public static Predicate<String> matcher(List<String> patterns) {
    List<Predicate<String>> finders = patterns.stream().map(pattern -> Pattern.compile(pattern).asPredicate()).toList();
    return text -> finders.stream().allMatch(finder -> finder.test(text));
  }
}
