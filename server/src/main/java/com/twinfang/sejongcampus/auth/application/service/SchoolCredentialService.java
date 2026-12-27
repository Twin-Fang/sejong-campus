package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.auth.core.SchoolLoginRejectedException;
import com.twinfang.sejongcampus.auth.infrastructure.properties.SchoolCredentialProperties;
import com.twinfang.sejongcampus.auth.infrastructure.repository.SchoolCredentialRepository;
import com.twinfang.sejongcampus.auth.infrastructure.repository.SchoolCredentialRepository.Encrypted;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.BiFunction;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 포털 비밀번호를 AES-256-GCM으로 암호화해 두고, 끊긴 학교 접속을 다시 이을 때만 푼다
// 회원 번호를 AAD로 묶어 다른 회원의 줄로 옮겨 쓰지 못하게 한다. 비밀번호를 돌려주는 메서드는 두지 않는다
@Slf4j
@Service
public class SchoolCredentialService {

  private static final int KEY_LENGTH = 32;
  private static final int NONCE_LENGTH = 12;
  private static final int TAG_BITS = 128;

  private final SchoolCredentialRepository repository;
  private final MemberService memberService;
  // 키를 설정하지 않은 서버에서는 null이다
  private final SecretKeySpec key;
  private final SecureRandom random = new SecureRandom();
  private final Map<UUID, Object> locks = new ConcurrentHashMap<>();

  public SchoolCredentialService(SchoolCredentialRepository repository, MemberService memberService, SchoolCredentialProperties properties) {
    this.repository = repository;
    this.memberService = memberService;
    this.key = toKey(properties.key());
  }

  // 학교 인증을 마친 비밀번호만 넘긴다. 키가 없으면 저장하지 않는다
  public void save(UUID memberId, String password) {
    if (key == null) {
      return;
    }
    byte[] nonce = new byte[NONCE_LENGTH];
    random.nextBytes(nonce);
    try {
      repository.save(memberId, new Encrypted(
          cipher(Cipher.ENCRYPT_MODE, memberId, nonce).doFinal(password.getBytes(StandardCharsets.UTF_8)), nonce));
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException("학교 비밀번호를 암호화하지 못했습니다", e);
    }
  }

  // 저장한 학번과 비밀번호로 login을 한 번 한다. 저장한 값이 없거나 학교가 거절하면 SCHOOL_LOGIN_REQUIRED로 답한다
  // 거절당한 값은 지워 다시 보내지 않으므로, login은 거절당한 때에만 SchoolLoginRejectedException을 던져야 한다
  // 같은 회원의 login은 차례로 한다. 기다리는 동안 앞에서 이어 둔 접속이 있는지 login 안에서 먼저 확인한다
  public <T> T login(UUID memberId, BiFunction<String, String, T> login) {
    synchronized (locks.computeIfAbsent(memberId, id -> new Object())) {
      Encrypted stored = key == null ? null : repository.find(memberId).orElse(null);
      String password = stored == null ? null : decrypt(memberId, stored);
      if (password == null) {
        throw new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED);
      }
      try {
        return login.apply(memberService.getMember(memberId).getStudentId(), password);
      } catch (SchoolLoginRejectedException e) {
        repository.delete(memberId, stored);
        log.warn("학교가 저장한 비밀번호를 거절해 지웠습니다");
        throw new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED);
      }
    }
  }

  // 키가 바뀌었으면 풀 수 없다. 다음에 로그인하면 새 키로 덮어쓴다
  private String decrypt(UUID memberId, Encrypted stored) {
    try {
      return new String(cipher(Cipher.DECRYPT_MODE, memberId, stored.nonce()).doFinal(stored.ciphertext()), StandardCharsets.UTF_8);
    } catch (GeneralSecurityException e) {
      log.error("저장한 학교 비밀번호를 복호화하지 못했습니다: {}", e.getClass().getSimpleName());
      return null;
    }
  }

  private Cipher cipher(int mode, UUID memberId, byte[] nonce) throws GeneralSecurityException {
    Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
    cipher.init(mode, key, new GCMParameterSpec(TAG_BITS, nonce));
    cipher.updateAAD(memberId.toString().getBytes(StandardCharsets.UTF_8));
    return cipher;
  }

  // 예외에 키가 섞이지 않게 원인을 붙이지 않는다
  private static SecretKeySpec toKey(String encoded) {
    if (encoded == null || encoded.isBlank()) {
      return null;
    }
    byte[] key;
    try {
      key = Base64.getDecoder().decode(encoded.strip());
    } catch (IllegalArgumentException e) {
      throw new IllegalStateException("app.school-credential.key가 base64가 아닙니다");
    }
    if (key.length != KEY_LENGTH) {
      throw new IllegalStateException("app.school-credential.key는 32바이트여야 합니다");
    }
    return new SecretKeySpec(key, "AES");
  }
}
