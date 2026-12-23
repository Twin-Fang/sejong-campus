package com.twinfang.sejongcampus.academic.application.service;

import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisClient;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Optional;
import java.util.concurrent.CompletableFuture;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

// 비밀번호는 로그인 요청에만 있어 그때 뒤에서 받는다. 비밀번호는 이 호출에만 쓰고 저장하지 않는다
@Slf4j
@Component
@RequiredArgsConstructor
public class AcademicCollector {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final SisClient sisClient;

  public AcademicData getNow(String studentId, String password) {
    return sisClient.getAcademicData(studentId, password, Term.at(LocalDate.now(SEOUL)));
  }

  // 받지 못해도 로그인은 그대로 되고 전에 받은 값을 남긴다. 다시 시도하지 않는다
  @Async
  public CompletableFuture<Optional<AcademicData>> collect(String studentId, String password) {
    try {
      return CompletableFuture.completedFuture(Optional.of(getNow(studentId, password)));
    } catch (RuntimeException e) {
      // 응답이나 입력값이 섞일 수 있는 예외 메시지는 남기지 않는다
      log.warn("학사정보시스템의 성적을 받지 못했습니다: {}", e.getClass().getSimpleName());
      return CompletableFuture.completedFuture(Optional.empty());
    }
  }
}
