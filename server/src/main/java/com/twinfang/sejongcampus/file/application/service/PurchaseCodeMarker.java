package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.file.core.FileType;
import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.util.Base64;
import java.util.Optional;
import java.util.UUID;
import java.util.zip.CRC32;
import javax.crypto.Mac;
import javax.crypto.SecretKey;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/** 산 파일에 어느 구매인지 알 수 있는 코드를 보이지 않게 넣고 다시 읽는다. 서버 키로 서명해서 지어낸 코드는 읽지 않는다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PurchaseCodeMarker {

  private static final String PREFIX = "SJC";
  private static final int CODE_BYTES = 32;
  // 32바이트를 base64로 적은 길이
  private static final int CODE_LENGTH = 43;
  private static final int PNG_HEADER_END = 33;

  private final SecretKey jwtSecretKey;

  /** 넣지 못하는 파일은 그대로 준다 */
  public byte[] mark(FileType type, byte[] file, UUID purchaseId) {
    try {
      byte[] code = (PREFIX + Base64.getUrlEncoder().withoutPadding().encodeToString(sign(purchaseId))).getBytes(StandardCharsets.ISO_8859_1);
      return switch (type) {
        case JPG -> insert(file, jpegMetadataEnd(file), jpegComment(code));
        case PNG -> insert(file, PNG_HEADER_END, pngText(code));
        case PDF -> insert(file, pdfEnd(file), pdfComment(code));
        default -> file;
      };
    } catch (IndexOutOfBoundsException | IllegalArgumentException e) {
      log.warn("구매 코드를 넣지 못해 원본을 줍니다: 구매 {}, {} {}", purchaseId, type, e.getMessage());
      return file;
    }
  }

  /** 코드가 여럿이면 마지막에 넣은 것을 준다 */
  public Optional<UUID> find(byte[] file) {
    String content = new String(file, StandardCharsets.ISO_8859_1);
    for (int at = content.lastIndexOf(PREFIX); at >= 0; at = content.lastIndexOf(PREFIX, at - 1)) {
      int from = at + PREFIX.length();
      Optional<UUID> found = from + CODE_LENGTH > content.length() ? Optional.empty() : read(content.substring(from, from + CODE_LENGTH));
      if (found.isPresent()) {
        return found;
      }
    }
    return Optional.empty();
  }

  private Optional<UUID> read(String text) {
    byte[] code;
    try {
      code = Base64.getUrlDecoder().decode(text);
    } catch (IllegalArgumentException e) {
      return Optional.empty();
    }
    ByteBuffer buffer = ByteBuffer.wrap(code);
    UUID purchaseId = new UUID(buffer.getLong(), buffer.getLong());
    return MessageDigest.isEqual(code, sign(purchaseId)) ? Optional.of(purchaseId) : Optional.empty();
  }

  // 구매 id 16바이트와 서명 16바이트
  private byte[] sign(UUID purchaseId) {
    try {
      Mac mac = Mac.getInstance("HmacSHA256");
      mac.init(jwtSecretKey);
      ByteBuffer code = ByteBuffer.allocate(CODE_BYTES).putLong(purchaseId.getMostSignificantBits()).putLong(purchaseId.getLeastSignificantBits());
      return code.put(mac.doFinal(("exam-purchase:" + purchaseId).getBytes(StandardCharsets.UTF_8)), 0, code.remaining()).array();
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException(e);
    }
  }

  // 앞에 있어야 하는 JFIF, EXIF 조각(E0~EF)의 뒤
  private int jpegMetadataEnd(byte[] file) {
    int at = 2;
    while ((file[at] & 0xFF) == 0xFF && (file[at + 1] & 0xF0) == 0xE0) {
      at += 2 + ((file[at + 2] & 0xFF) << 8 | file[at + 3] & 0xFF);
    }
    if ((file[at] & 0xFF) != 0xFF) {
      throw new IllegalArgumentException("조각의 길이가 맞지 않습니다");
    }
    return at;
  }

  private byte[] jpegComment(byte[] code) {
    return ByteBuffer.allocate(code.length + 4).putShort((short) 0xFFFE).putShort((short) (code.length + 2)).put(code).array();
  }

  private byte[] pngText(byte[] code) {
    byte[] body = ByteBuffer.allocate(code.length + 12).put("tEXtComment\0".getBytes(StandardCharsets.ISO_8859_1)).put(code).array();
    CRC32 crc = new CRC32();
    crc.update(body);
    return ByteBuffer.allocate(body.length + 8).putInt(body.length - 4).put(body).putInt((int) crc.getValue()).array();
  }

  // 문서를 다시 저장하면 글자나 암호가 깨질 수 있어, 문서가 끝난 뒤에 주석 한 줄만 더한다. 서명한 문서는 그것도 고친 것으로 보인다
  private int pdfEnd(byte[] file) {
    if (new String(file, StandardCharsets.ISO_8859_1).contains("/ByteRange")) {
      throw new IllegalArgumentException("서명한 문서입니다");
    }
    return file.length;
  }

  private byte[] pdfComment(byte[] code) {
    return ByteBuffer.allocate(code.length + 3).put((byte) '\n').put((byte) '%').put(code).put((byte) '\n').array();
  }

  private byte[] insert(byte[] file, int at, byte[] added) {
    ByteArrayOutputStream out = new ByteArrayOutputStream(file.length + added.length);
    out.write(file, 0, at);
    out.writeBytes(added);
    out.write(file, at, file.length - at);
    return out.toByteArray();
  }
}
