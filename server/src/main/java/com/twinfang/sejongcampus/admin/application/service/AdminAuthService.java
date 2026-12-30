package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.infrastructure.properties.AdminProperties;
import com.twinfang.sejongcampus.admin.infrastructure.properties.AdminProperties.Account;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminLoginAttemptRepository;
import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.auth.application.service.AuthService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AdminAuthService {

  private static final int ATTEMPT_LIMIT = 5;
  private static final Duration BLOCK_DURATION = Duration.ofMinutes(10);

  private final AdminProperties properties;
  private final AdminLoginAttemptRepository adminLoginAttemptRepository;
  private final AuthService authService;
  private final MemberRepository memberRepository;
  private final AppAdminRepository appAdminRepository;

  /** 비상용 계정이면 아이디를, 등록한 학생이면 회원 번호를 돌려준다 */
  public String authenticate(String username, String password, String address) {
    // 동시에 여러 번 시도해도 한도를 넘지 않게 확인하기 전에 센다
    int attempts = adminLoginAttemptRepository.increase(address, ATTEMPT_LIMIT, Instant.now().minus(BLOCK_DURATION));
    if (attempts > ATTEMPT_LIMIT) {
      throw new CustomException(ErrorCode.ADMIN_TOO_MANY_ATTEMPTS);
    }
    // 끝까지, &와 |=로 비교해 어느 계정의 어느 값이 맞는지 시간 차로 드러나지 않게 한다
    boolean matched = false;
    for (Account account : properties.accounts()) {
      matched |= matches(username, account.username()) & matches(password, account.password());
    }
    String subject = matched ? username : authenticateStudent(username.strip(), password, address);
    adminLoginAttemptRepository.delete(address);
    return subject;
  }

  // 등록하지 않은 학번은 학교에 묻지 않는다. 누가 관리자인지 드러나지 않게 비밀번호가 틀린 것과 같은 오류로 답한다
  private String authenticateStudent(String studentId, String password, String address) {
    UUID memberId = memberRepository.findByStudentIdAndConsentedAtIsNotNull(studentId)
        .map(Member::getId)
        .filter(id -> appAdminRepository.findAdmin(id).isPresent())
        .orElseThrow(() -> new CustomException(ErrorCode.WRONG_CREDENTIALS));
    authService.authenticate(studentId, password, address);
    return memberId.toString();
  }

  /** 학번으로 로그인한 관리자의 회원 번호. 비상용 계정이면 비어 있다 */
  public static Optional<UUID> memberId(String subject) {
    try {
      return Optional.of(UUID.fromString(subject));
    } catch (IllegalArgumentException e) {
      return Optional.empty();
    }
  }

  public boolean isEmergency(String subject) {
    return properties.accounts().stream().anyMatch(account -> subject.equals(account.username()));
  }

  // 관리 기록에 남길 이름. 비상용 계정에 이름이 없으면 아이디를 남긴다
  public String displayName(String username) {
    Optional<String> student = memberId(username).flatMap(appAdminRepository::findName);
    if (student.isPresent()) {
      return student.get();
    }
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
