package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.community.infrastructure.repository.PostEmbeddingRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.PostEmbeddingRepository.PostText;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.Document;
import java.util.List;
import java.util.concurrent.atomic.AtomicBoolean;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 새로 쓰거나 고친 글을 임베딩한다. 글을 쓰는 요청은 AI 서버를 기다리지 않는다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PostEmbeddingCollector {

  private static final int BATCH_SIZE = 16;
  private static final int MAX_POSTS_PER_RUN = 160;

  private final PostEmbeddingRepository embeddingRepository;
  private final WorkerClient workerClient;
  private final SettingService settingService;
  private final AtomicBoolean running = new AtomicBoolean();

  // AI를 기다리는 동안 한 스레드를 함께 쓰는 다른 예약 작업이 밀리지 않게 따로 돈다
  @Async
  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1M")
  public void collect() {
    if (!running.compareAndSet(false, true)) {
      return;
    }
    try {
      embeddingRepository.deleteOfDeletedPosts();
      int saved = 0;
      while (saved < MAX_POSTS_PER_RUN) {
        List<PostText> posts = findNextBatch();
        // 실패하면 AI 서버가 멈춘 것일 수 있어 다음 차례에 잇는다
        if (posts.isEmpty() || !embed(posts)) {
          break;
        }
        saved += posts.size();
      }
      if (saved > 0) {
        log.info("글 {}개의 임베딩 저장", saved);
      }
    } finally {
      running.set(false);
    }
  }

  // 한 글 때문에 묶음이 실패했을 수 있어 실패한 글은 하나씩 다시 한다
  private List<PostText> findNextBatch() {
    List<PostText> posts = embeddingRepository.findUnembedded(settingService.getText(SettingDefinition.EMBEDDING_MODEL), BATCH_SIZE);
    return !posts.isEmpty() && posts.getFirst().failed() ? posts.subList(0, 1) : posts.stream().filter(post -> !post.failed()).toList();
  }

  private boolean embed(List<PostText> posts) {
    try {
      List<float[]> embeddings = workerClient.embedDocuments(posts.stream().map(post -> new Document(post.title(), post.content())).toList());
      for (int index = 0; index < posts.size(); index++) {
        embeddingRepository.save(posts.get(index), embeddings.get(index));
      }
      return true;
    } catch (CustomException e) {
      log.warn("글 {}개를 임베딩하지 못해 다음에 다시 한다: {}", posts.size(), e.getErrorCode());
      posts.forEach(post -> embeddingRepository.save(post, null));
      return false;
    }
  }
}
