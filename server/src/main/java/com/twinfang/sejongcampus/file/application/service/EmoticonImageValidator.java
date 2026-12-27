package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FileType;
import java.io.IOException;
import java.nio.BufferUnderflowException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import org.springframework.stereotype.Component;

/** 이모티콘으로 쓸 그림은 정사각형이고 움직이지 않아야 한다. PNG와 WEBP의 앞부분만 읽는다 */
@Component
class EmoticonImageValidator {

  private static final int WEBP_ANIMATION_FLAG = 0x02;

  private record Size(int width, int height, boolean animated) {
  }

  void validate(FileType type, Path file) throws IOException {
    byte[] bytes = Files.readAllBytes(file);
    Size size;
    try {
      size = type == FileType.PNG ? readPng(bytes) : readWebp(bytes);
    } catch (BufferUnderflowException | IndexOutOfBoundsException e) {
      throw new CustomException(ErrorCode.FILE_CONTENT_MISMATCH);
    }
    if (size.animated()) {
      throw new CustomException(ErrorCode.EMOTICON_IMAGE_ANIMATED);
    }
    if (size.width() != size.height()) {
      throw new CustomException(ErrorCode.EMOTICON_IMAGE_NOT_SQUARE);
    }
  }

  // 움직이는 PNG는 그림이 시작하기 전에 acTL 조각이 있다
  private Size readPng(byte[] bytes) {
    ByteBuffer buffer = ByteBuffer.wrap(bytes);
    boolean animated = false;
    for (int at = 8; !name(bytes, at + 4).equals("IDAT"); at = Math.addExact(at, Math.addExact(Math.max(buffer.getInt(at), 0), 12))) {
      animated |= name(bytes, at + 4).equals("acTL");
    }
    return new Size(buffer.getInt(16), buffer.getInt(20), animated);
  }

  private Size readWebp(byte[] bytes) {
    ByteBuffer buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
    return switch (name(bytes, 12)) {
      case "VP8X" -> new Size(buffer.getInt(24) & 0xFFFFFF, buffer.getInt(26) >>> 8, (bytes[20] & WEBP_ANIMATION_FLAG) != 0);
      case "VP8L" -> new Size(buffer.getInt(21) & 0x3FFF, buffer.getInt(21) >>> 14 & 0x3FFF, false);
      default -> new Size(buffer.getShort(26) & 0x3FFF, buffer.getShort(28) & 0x3FFF, false);
    };
  }

  private String name(byte[] bytes, int at) {
    return new String(bytes, at, 4, StandardCharsets.ISO_8859_1);
  }
}
