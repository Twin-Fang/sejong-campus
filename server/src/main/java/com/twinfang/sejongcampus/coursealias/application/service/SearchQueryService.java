package com.twinfang.sejongcampus.coursealias.application.service;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.core.SearchText;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 학생이 쓰는 검색이 함께 쓰는 검색어 해석. AI를 부르지 않는다 */
@Service
@RequiredArgsConstructor
public class SearchQueryService {

  private static final int MAX_ALIAS_WORDS = 8;

  private final CourseAliasIndex aliasIndex;

  public SearchQuery parse(String query) {
    if (query == null || query.isBlank()) {
      return new SearchQuery(List.of(), List.of());
    }
    List<String> words = SearchText.toWords(query);
    if (words.isEmpty()) {
      return SearchQuery.NOTHING;
    }
    Map<String, List<String>> courseNames = aliasIndex.getCourseNames();
    return new SearchQuery(words.stream().map(SearchText::toPattern).toList(),
        IntStream.range(0, words.size()).mapToObj(index -> toPattern(words, index, courseNames)).toList());
  }

  // 낱말 그대로거나, 이 낱말이 든 이어진 낱말들이 별칭이면 그 과목 이름이어도 맞는다
  private String toPattern(List<String> words, int index, Map<String, List<String>> courseNames) {
    Stream<String> names = IntStream.rangeClosed(Math.max(0, index - MAX_ALIAS_WORDS + 1), index).boxed()
        .flatMap(start -> IntStream.rangeClosed(index + 1, Math.min(words.size(), start + MAX_ALIAS_WORDS))
            .mapToObj(end -> CourseAliasIndex.toKey(words.subList(start, end))))
        .flatMap(key -> courseNames.getOrDefault(key, List.of()).stream());
    return Stream.concat(Stream.of(words.get(index)), names).distinct().map(SearchText::toPattern).collect(Collectors.joining("|"));
  }
}
