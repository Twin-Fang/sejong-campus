package com.twinfang.sejongcampus.coursealias.application.service;

import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.coursealias.application.dto.response.CourseAliasResponse;
import com.twinfang.sejongcampus.coursealias.infrastructure.repository.CourseAliasRepository;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Component;

/** 별칭에서 과목 이름을 찾는 표. 검색할 때마다 읽지 않게 메모리에 둔다 */
@Component
@RequiredArgsConstructor
public class CourseAliasIndex {

  static final String CACHE = "course-aliases";
  // 한 글자 별칭은 거의 모든 검색어와 겹친다
  private static final int MIN_KEY_LENGTH = 2;
  private static final Pattern LAST_NUMBER = Pattern.compile("(?<![0-9])[0-9]$");

  private final CourseAliasRepository aliasRepository;

  // 값은 normalize한 과목 이름이다
  @Cacheable(cacheNames = CACHE)
  public Map<String, List<String>> getCourseNames() {
    return aliasRepository.findAllWithAlias().stream()
        .flatMap(course -> course.aliases().stream()
            .map(alias -> toKey(SearchText.toWords(alias)))
            // 미적분학으로 미적분학1을 찾듯이 calculus로도 Calculus 1을 찾는다
            .flatMap(key -> Stream.of(key, LAST_NUMBER.matcher(key).replaceAll("")))
            .map(key -> Map.entry(key, toName(course))))
        .filter(entry -> entry.getKey().length() >= MIN_KEY_LENGTH && !entry.getValue().isEmpty())
        .distinct()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  // Data Structures와 data structure처럼 복수형만 다른 이름을 같게 본다
  static String toKey(List<String> words) {
    return words.stream().map(word -> word.matches("[a-z]{3,}[^s]s") ? word.substring(0, word.length() - 1) : word)
        .collect(Collectors.joining());
  }

  private String toName(CourseAliasResponse course) {
    return SearchText.normalize(course.courseName().replace('|', ' '));
  }
}
