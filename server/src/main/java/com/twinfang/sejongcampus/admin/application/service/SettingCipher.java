package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.infrastructure.properties.AdminProperties;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.Base64;
import java.util.Optional;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

// AES-GCM. 저장 형식은 base64(IV + 암호문)이고, 설정 이름을 AAD로 묶어 다른 설정에 옮겨 쓰지 못하게 한다
@Slf4j
@Component
@RequiredArgsConstructor
public class SettingCipher {

  private static final int IV_LENGTH = 12;
  private static final int TAG_BITS = 128;

  private final AdminProperties properties;
  private final SecureRandom random = new SecureRandom();

  public String encrypt(String name, String plain) {
    byte[] iv = new byte[IV_LENGTH];
    random.nextBytes(iv);
    try {
      byte[] encrypted = cipher(Cipher.ENCRYPT_MODE, name, iv).doFinal(plain.getBytes(StandardCharsets.UTF_8));
      byte[] joined = Arrays.copyOf(iv, IV_LENGTH + encrypted.length);
      System.arraycopy(encrypted, 0, joined, IV_LENGTH, encrypted.length);
      return Base64.getEncoder().encodeToString(joined);
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException("설정 값을 암호화하지 못했습니다", e);
    }
  }

  // 키가 없거나 바뀌면 빈 값이다. 그러면 워커는 환경 변수 값을 쓴다
  public Optional<String> decrypt(String name, String stored) {
    if (!hasKey()) {
      log.error("settings-key가 없어 설정을 읽지 못했습니다: {}", name);
      return Optional.empty();
    }
    try {
      byte[] joined = Base64.getDecoder().decode(stored);
      byte[] plain = cipher(Cipher.DECRYPT_MODE, name, Arrays.copyOf(joined, IV_LENGTH))
          .doFinal(joined, IV_LENGTH, joined.length - IV_LENGTH);
      return Optional.of(new String(plain, StandardCharsets.UTF_8));
    } catch (GeneralSecurityException e) {
      log.error("설정을 복호화하지 못했습니다: {}", name);
      return Optional.empty();
    }
  }

  private Cipher cipher(int mode, String name, byte[] iv) throws GeneralSecurityException {
    if (!hasKey()) {
      throw new CustomException(ErrorCode.SETTINGS_KEY_MISSING);
    }
    byte[] key = MessageDigest.getInstance("SHA-256")
        .digest(properties.settingsKey().getBytes(StandardCharsets.UTF_8));
    Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
    cipher.init(mode, new SecretKeySpec(key, "AES"), new GCMParameterSpec(TAG_BITS, iv));
    cipher.updateAAD(name.getBytes(StandardCharsets.UTF_8));
    return cipher;
  }

  private boolean hasKey() {
    return properties.settingsKey() != null && !properties.settingsKey().isBlank();
  }
}
