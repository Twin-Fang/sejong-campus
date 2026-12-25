package com.twinfang.sejongcampus.professor.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import java.util.List;
import java.util.concurrent.Semaphore;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class SimilarProfessorFinder {

  // 인공지능, 로봇, 보안처럼 분야를 적은 말은 0.59~0.75에서 맞는 교수가 나오고, 0.76부터는 상관없는 교수가 늘어난다(#914에서 잰 값)
  private static final double MAX_DISTANCE = 0.75;
  // 인공지능은 150명쯤 나온다. 연구분야를 영어로 적은 교수가 50번째 뒤에도 있어 짧게 자르지 않는다
  private static final int LIMIT = 200;

  private final ProfessorRepository professorRepository;
  private final WorkerClient workerClient;
  // 로그인 없이 부를 수 있어, 요청이 몰리거나 AI 서버가 느려져도 질문 답변까지 밀리지 않게 한다
  private final Semaphore requests = new Semaphore(3);

  // 같은 검색어를 AI 서버에 다시 묻지 않는다. 실패하면 예외가 나서 저장하지 않는다
  @Cacheable(cacheNames = "similar-professors")
  public List<String> find(String query) {
    if (!requests.tryAcquire()) {
      throw new CustomException(ErrorCode.AI_UNAVAILABLE);
    }
    try {
      return professorRepository.findSimilarKeys(workerClient.embed(query), MAX_DISTANCE, LIMIT);
    } finally {
      requests.release();
    }
  }
}
