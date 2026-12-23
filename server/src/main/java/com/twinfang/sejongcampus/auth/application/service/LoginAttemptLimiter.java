package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.auth.infrastructure.repository.LoginFailureRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.LocalDate;
import java.time.ZoneId;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 우리 서비스를 거쳐 학생의 포털 계정이 잠기지 않도록 하루에 틀릴 수 있는 횟수를 막는다
@Component
@RequiredArgsConstructor
public class LoginAttemptLimiter {

  private static final int DAILY_LIMIT = 3;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final LoginFailureRepository loginFailureRepository;

  public void check(String address, String studentId) {
    if (loginFailureRepository.count(address, studentId, LocalDate.now(SEOUL)) >= DAILY_LIMIT) {
      throw new CustomException(ErrorCode.TOO_MANY_ATTEMPTS);
    }
  }

  // 가입하지 않은 사람의 학번과 주소도 있으므로 지난 날의 기록은 지운다
  public void recordFailure(String address, String studentId) {
    LocalDate today = LocalDate.now(SEOUL);
    loginFailureRepository.deleteBefore(today);
    loginFailureRepository.increase(address, studentId, today);
  }

  // 어느 주소에서 틀렸는지와 상관없이 오늘 기록을 지우고, 지운 기록이 있었는지 돌려준다
  public boolean reset(String studentId) {
    return loginFailureRepository.delete(studentId, LocalDate.now(SEOUL)) > 0;
  }
}
