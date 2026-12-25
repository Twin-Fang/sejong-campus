package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.core.SearchText;
import java.util.List;
import java.util.Locale;
import java.util.function.Function;
import java.util.regex.Pattern;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/** 뜻이 비슷한 것을 찾는 검색이 함께 쓴다. 글자로 찾은 결과에 덧붙이는 것이라 AI 서버가 멈추면 오류 대신 빈 목록을 준다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SimilarSearch {

  private static final int MIN_QUERY_LENGTH = 2;
  // "인공ㅈ"처럼 받침이나 모음이 아직 붙지 않은 글자
  private static final Pattern UNFINISHED = Pattern.compile("[\\u1100-\\u11ff]");

  private final QueryEmbedder queryEmbedder;

  // finder는 검색어의 임베딩을 받아 가까운 것을 찾는다
  public <T> List<T> find(String query, Function<float[], List<T>> finder) {
    String text = SearchText.normalize(query);
    // 글자를 치는 중인 말은 뜻을 견주면 상관없는 것만 나온다
    if (text.length() < MIN_QUERY_LENGTH || UNFINISHED.matcher(text).find()) {
      return List.of();
    }
    float[] embedding;
    try {
      embedding = queryEmbedder.embed(query.strip().toLowerCase(Locale.ROOT));
    } catch (CustomException e) {
      log.warn("검색어를 임베딩하지 못해 뜻이 비슷한 결과를 비워 준다: {}", e.getErrorCode());
      return List.of();
    }
    return finder.apply(embedding);
  }
}
