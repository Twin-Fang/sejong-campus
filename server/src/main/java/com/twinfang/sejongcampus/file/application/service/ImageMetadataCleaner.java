package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FileType;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.BufferUnderflowException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Set;
import org.springframework.stereotype.Component;

/** 사진에서 찍은 곳, 기기, 시각 같은 정보를 지운다. 화질이 떨어지지 않게 다시 그리지 않고 그 정보가 든 조각만 뺀다 */
@Component
public class ImageMetadataCleaner {

  private static final Set<String> PNG_METADATA = Set.of("eXIf", "tEXt", "iTXt", "zTXt", "tIME");
  private static final int PNG_SIGNATURE = 8;
  private static final int WEBP_HEADER = 12;
  private static final int WEBP_EXIF_AND_XMP_FLAGS = 0x0C;

  public void clean(FileType type, Path file) throws IOException {
    try {
      switch (type) {
        case JPG -> Files.write(file, cleanJpeg(Files.readAllBytes(file)));
        case PNG -> Files.write(file, cleanPng(Files.readAllBytes(file)));
        case WEBP -> Files.write(file, cleanWebp(Files.readAllBytes(file)));
        default -> {
        }
      }
    } catch (BufferUnderflowException | IndexOutOfBoundsException | IllegalArgumentException e) {
      throw new CustomException(ErrorCode.FILE_CONTENT_MISMATCH);
    }
  }

  // 휴대폰은 사진이 끝난 뒤에 작은 사진을 더 붙이고 거기에도 위치를 적어서, 첫 사진이 끝나면 멈춘다
  private byte[] cleanJpeg(byte[] in) {
    ByteArrayOutputStream body = new ByteArrayOutputStream(in.length);
    int orientation = 1;
    int at = 2;
    while (true) {
      int marker = in[at + 1] & 0xFF;
      if ((in[at] & 0xFF) != 0xFF) {
        throw new IllegalArgumentException();
      }
      if (marker == 0xFF) {
        at++;
        continue;
      }
      if (marker == 0xD9) {
        body.write(in, at, 2);
        break;
      }
      int end = at + 2 + ((in[at + 2] & 0xFF) << 8 | in[at + 3] & 0xFF);
      if (marker == 0xE1) {
        orientation = Math.max(orientation, orientation(ByteBuffer.wrap(in, at + 4, end - at - 4).slice()));
      } else if (marker == 0xDA) {
        end = scanEnd(in, end);
        body.write(in, at, end - at);
      } else if (!isJpegMetadata(marker, in, at + 4)) {
        body.write(in, at, end - at);
      }
      at = end;
    }
    ByteArrayOutputStream out = new ByteArrayOutputStream(body.size() + 40);
    out.write(in, 0, 2);
    if (orientation > 1) {
      out.writeBytes(orientationSegment(orientation));
    }
    out.writeBytes(body.toByteArray());
    return out.toByteArray();
  }

  // APP2는 색 정보(ICC)일 때만 남긴다. APP13은 IPTC, FE는 설명이다
  private boolean isJpegMetadata(int marker, byte[] in, int from) {
    return marker == 0xED || marker == 0xFE
        || marker == 0xE2 && !new String(in, from, 11, StandardCharsets.ISO_8859_1).equals("ICC_PROFILE");
  }

  // 압축된 그림 안의 FF 뒤에는 00이나 D0~D7만 온다
  private int scanEnd(byte[] in, int from) {
    int at = from;
    while ((in[at] & 0xFF) != 0xFF || in[at + 1] == 0 || (in[at + 1] & 0xF8) == 0xD0) {
      at++;
    }
    return at;
  }

  // 돌려 찍은 사진이 눕지 않게 방향만 읽어 둔다. 없거나 모르는 값이면 1이다
  private int orientation(ByteBuffer app1) {
    if (app1.remaining() < 14 || app1.getInt(0) != 0x45786966) {
      return 1;
    }
    ByteBuffer tiff = app1.slice(6, app1.remaining() - 6);
    tiff.order(tiff.get(0) == 'I' ? ByteOrder.LITTLE_ENDIAN : ByteOrder.BIG_ENDIAN);
    int directory = tiff.getInt(4);
    int count = tiff.getShort(directory) & 0xFFFF;
    for (int i = 0; i < count; i++) {
      int entry = directory + 2 + i * 12;
      if ((tiff.getShort(entry) & 0xFFFF) == 0x0112) {
        int value = tiff.getShort(entry + 8);
        return value >= 1 && value <= 8 ? value : 1;
      }
    }
    return 1;
  }

  private byte[] orientationSegment(int orientation) {
    return ByteBuffer.allocate(36)
        .putShort((short) 0xFFE1).putShort((short) 34)
        .put("Exif\0\0MM".getBytes(StandardCharsets.ISO_8859_1)).putShort((short) 42).putInt(8)
        .putShort((short) 1).putShort((short) 0x0112).putShort((short) 3).putInt(1).putShort((short) orientation).putShort((short) 0)
        .putInt(0)
        .array();
  }

  private byte[] cleanPng(byte[] in) {
    ByteArrayOutputStream out = new ByteArrayOutputStream(in.length);
    out.write(in, 0, PNG_SIGNATURE);
    ByteBuffer buffer = ByteBuffer.wrap(in);
    int at = PNG_SIGNATURE;
    String type;
    do {
      int size = Math.addExact(buffer.getInt(at), 12);
      type = new String(in, at + 4, 4, StandardCharsets.ISO_8859_1);
      if (size < 12) {
        throw new IllegalArgumentException();
      }
      if (!PNG_METADATA.contains(type)) {
        out.write(in, at, size);
      }
      at += size;
    } while (!type.equals("IEND"));
    return out.toByteArray();
  }

  private byte[] cleanWebp(byte[] in) {
    ByteArrayOutputStream out = new ByteArrayOutputStream(in.length);
    out.write(in, 0, WEBP_HEADER);
    ByteBuffer buffer = ByteBuffer.wrap(in).order(ByteOrder.LITTLE_ENDIAN);
    int end = Math.min(in.length, Math.addExact(buffer.getInt(4), 8));
    for (int at = WEBP_HEADER; at < end; ) {
      String type = new String(in, at, 4, StandardCharsets.ISO_8859_1);
      int length = buffer.getInt(at + 4);
      int size = Math.addExact(length + (length & 1), 8);
      if (length < 0) {
        throw new IllegalArgumentException();
      }
      if (type.equals("VP8X")) {
        in[at + 8] &= ~WEBP_EXIF_AND_XMP_FLAGS;
      }
      if (!type.equals("EXIF") && !type.equals("XMP ")) {
        out.write(in, at, Math.min(size, in.length - at));
      }
      at += size;
    }
    byte[] cleaned = out.toByteArray();
    ByteBuffer.wrap(cleaned).order(ByteOrder.LITTLE_ENDIAN).putInt(4, cleaned.length - 8);
    return cleaned;
  }
}
