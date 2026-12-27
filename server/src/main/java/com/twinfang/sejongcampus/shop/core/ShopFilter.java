package com.twinfang.sejongcampus.shop.core;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.core.SearchText;
import java.util.List;
import java.util.UUID;

/**
 * 가게를 거르는 조건. 비어 있는 것은 거르지 않는다. kind가 비어 있으면 bars일 때만 술집을 함께 준다.
 * 이름을 저장하지 않으므로, query는 저장한 검색어와 맞추고 placeIds는 화면이 같은 말로 카카오맵에서 찾은 장소의 ID를 받는다. 둘 가운데 하나만 맞아도 준다
 */
public record ShopFilter(UUID areaId, ShopKind kind, boolean bars, String query, List<String> placeIds) {

  /** query의 낱말마다 정규식 하나. 비어 있으면 거르지 않고, 기호만 적으면 아무 검색어와도 맞지 않는다 */
  public static String[] patterns(String query) {
    List<String> words = SearchText.toWords(query);
    return words.isEmpty() && !query.isBlank() ? SearchQuery.NOTHING.patternArray() : words.stream().map(SearchText::toPattern).toArray(String[]::new);
  }
}
