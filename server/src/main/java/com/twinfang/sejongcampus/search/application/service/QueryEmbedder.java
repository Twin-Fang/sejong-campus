package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import java.util.concurrent.Semaphore;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class QueryEmbedder {

  private static final String CACHE = "query-embeddings";

  private final WorkerClient workerClient;
  // 요청이 몰리거나 AI 서버가 느려져도 질문 답변까지 밀리지 않게 한다
  private final Semaphore requests = new Semaphore(3);

  // 같은 검색어를 AI 서버에 다시 묻지 않는다. 실패하면 예외가 나서 저장하지 않는다
  @Cacheable(cacheNames = CACHE)
  public float[] embed(String query) {
    if (!requests.tryAcquire()) {
      throw new CustomException(ErrorCode.AI_UNAVAILABLE);
    }
    try {
      return workerClient.embed(query);
    } finally {
      requests.release();
    }
  }

  @CacheEvict(cacheNames = CACHE, allEntries = true)
  public void clear() {
  }
}
