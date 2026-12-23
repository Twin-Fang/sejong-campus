package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.infrastructure.properties.AdminProperties;
import com.twinfang.sejongcampus.admin.infrastructure.properties.AdminProperties.Account;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AdminAuthService {

  private static final int ATTEMPT_LIMIT = 5;
  private static final Duration BLOCK_DURATION = Duration.ofMinutes(10);

  private final AdminProperties properties;
  private final Map<String, Attempts> attempts = new ConcurrentHashMap<>();

  private record Attempts(int count, Instant last) {
  }

  public void authenticate(String username, String password, String address) {
    // 동시에 여러 번 시도해도 한도를 넘지 않게 확인하기 전에 센다
    Attempts current = attempts.compute(address, (key, previous) ->
        previous == null || previous.last().plus(BLOCK_DURATION).isBefore(Instant.now())
            ? new Attempts(1, Instant.now())
            : previous.count() >= ATTEMPT_LIMIT
                ? new Attempts(ATTEMPT_LIMIT + 1, previous.last())
                : new Attempts(previous.count() + 1, Instant.now()));
    if (current.count() > ATTEMPT_LIMIT) {
      throw new CustomException(ErrorCode.ADMIN_TOO_MANY_ATTEMPTS);
    }
    // 끝까지, &와 |=로 비교해 어느 계정의 어느 값이 맞는지 시간 차로 드러나지 않게 한다
    boolean matched = false;
    for (Account account : properties.accounts()) {
      matched |= matches(username, account.username()) & matches(password, account.password());
    }
    if (!matched) {
      throw new CustomException(ErrorCode.ADMIN_WRONG_CREDENTIALS);
    }
    attempts.remove(address);
  }

  // 설정 변경 기록에 남길 이름. 이름이 없으면 아이디를 남긴다
  public String displayName(String username) {
    return properties.accounts().stream()
        .filter(account -> username.equals(account.username()) && account.name() != null && !account.name().isBlank())
        .map(Account::name)
        .findFirst()
        .orElse(username);
  }

  private boolean matches(String given, String expected) {
    return expected != null && !expected.isBlank()
        && MessageDigest.isEqual(given.getBytes(StandardCharsets.UTF_8), expected.getBytes(StandardCharsets.UTF_8));
  }
}
