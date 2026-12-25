package com.twinfang.sejongcampus.community.infrastructure.repository;

// 검색어와 뜻이 비슷한 글을 고르는 조건. SQL에 Arrays.toString한 :embedding이 있어야 하고 글의 별칭은 p다
public final class SimilarPostSql {

  public static final String JOIN = " JOIN community_post_embedding e ON e.post_id = p.id ";
  // 글 76개와 검색어 54개로 잰 값(#926). 0.68부터는 맞는 글보다 상관없는 글이 더 많이 늘어난다. 못 찾더라도 상관없는 글은 덜 보이게 한다
  public static final String CONDITION = " e.embedding <=> CAST(:embedding AS vector) <= 0.66 ";
  public static final String NEAREST = " ORDER BY e.embedding <=> CAST(:embedding AS vector), p.id LIMIT 10";

  private SimilarPostSql() {
  }
}
