package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.auth.infrastructure.properties.AuthProperties;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.Arrays;
import java.util.Base64;
import java.util.UUID;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.stereotype.Component;

/** 현장에서 보여 줄 QR의 값. 신청의 id와 쓸 수 있는 시각을 서명한 것이고, 누구인지는 넣지 않는다 */
@Component
class EntryTickets {

  private static final String ALGORITHM = "HmacSHA256";
  private static final int BODY_LENGTH = 2 * Long.BYTES + Integer.BYTES;
  private static final int SIGNATURE_LENGTH = 16;

  private final SecretKeySpec key;

  // 로그인 토큰의 키를 그대로 쓰지 않고 여기에만 쓰는 키를 만든다
  EntryTickets(AuthProperties authProperties) {
    byte[] secret = authProperties.jwtSecret().getBytes(StandardCharsets.UTF_8);
    this.key = new SecretKeySpec(sign(new SecretKeySpec(secret, ALGORITHM), "entry-ticket".getBytes(StandardCharsets.UTF_8)), ALGORITHM);
  }

  String issue(UUID entryId, Instant expiresAt) {
    byte[] body = ByteBuffer.allocate(BODY_LENGTH).putLong(entryId.getMostSignificantBits()).putLong(entryId.getLeastSignificantBits())
        .putInt((int) expiresAt.getEpochSecond()).array();
    byte[] code = ByteBuffer.allocate(BODY_LENGTH + SIGNATURE_LENGTH).put(body).put(sign(key, body), 0, SIGNATURE_LENGTH).array();
    return Base64.getUrlEncoder().withoutPadding().encodeToString(code);
  }

  /** 신청의 id를 준다 */
  UUID read(String code) {
    byte[] bytes = decode(code);
    byte[] body = Arrays.copyOf(bytes, BODY_LENGTH);
    byte[] signature = Arrays.copyOfRange(bytes, BODY_LENGTH, bytes.length);
    if (!MessageDigest.isEqual(signature, Arrays.copyOf(sign(key, body), SIGNATURE_LENGTH))) {
      throw new CustomException(ErrorCode.ENTRY_TICKET_WRONG);
    }
    ByteBuffer buffer = ByteBuffer.wrap(body);
    UUID entryId = new UUID(buffer.getLong(), buffer.getLong());
    if (!Instant.now().isBefore(Instant.ofEpochSecond(buffer.getInt()))) {
      throw new CustomException(ErrorCode.ENTRY_TICKET_EXPIRED);
    }
    return entryId;
  }

  private byte[] decode(String code) {
    try {
      byte[] bytes = Base64.getUrlDecoder().decode(code);
      if (bytes.length == BODY_LENGTH + SIGNATURE_LENGTH) {
        return bytes;
      }
    } catch (IllegalArgumentException e) {
      // 우리 QR이 아니다. 아래에서 같은 말로 알린다
    }
    throw new CustomException(ErrorCode.ENTRY_TICKET_WRONG);
  }

  private static byte[] sign(SecretKeySpec key, byte[] value) {
    try {
      Mac mac = Mac.getInstance(ALGORITHM);
      mac.init(key);
      return mac.doFinal(value);
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException(e);
    }
  }
}
