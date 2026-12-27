package com.twinfang.sejongcampus.competency.application.service;

import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import com.twinfang.sejongcampus.competency.core.Competency;
import com.twinfang.sejongcampus.competency.infrastructure.client.DodreamClient;
import java.util.Optional;
import java.util.concurrent.CompletableFuture;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

// 로그인할 때 받은 비밀번호로 뒤에서 점수를 받는다
@Slf4j
@Component
@RequiredArgsConstructor
public class CompetencyCollector {

  private final SchoolGate schoolGate;
  private final DodreamClient dodreamClient;

  // 점수를 못 받아도 로그인은 그대로 되어야 하므로 실패하면 비워서 돌려준다
  @Async
  public CompletableFuture<Optional<Competency>> collect(String studentId, String password) {
    try {
      return CompletableFuture.completedFuture(Optional.of(schoolGate.inBackground(() -> dodreamClient.getCompetency(studentId, password))));
    } catch (RuntimeException e) {
      // 응답이나 입력값이 섞일 수 있는 예외 메시지는 남기지 않는다
      log.warn("두드림 역량 점수를 받지 못했습니다: {}", e.getClass().getSimpleName());
      return CompletableFuture.completedFuture(Optional.empty());
    }
  }
}
