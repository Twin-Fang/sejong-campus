package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.core.FileType;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.zip.ZipEntry;
import java.util.zip.ZipException;
import java.util.zip.ZipFile;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;

/** 이름과 형식은 보낸 쪽이 마음대로 적을 수 있어, 확장자와 실제 내용이 서로 맞는지까지 본다 */
@Component
@RequiredArgsConstructor
public class FileValidator {

  private static final int HEAD_BYTES = 1024;
  private static final String OLE = "\u00d0\u00cf\u0011\u00e0\u00a1\u00b1\u001a\u00e1";

  private final EmoticonImageValidator emoticonImageValidator;

  public FileType validate(FilePurpose purpose, String originalName, Path file) throws IOException {
    long size = Files.size(file);
    if (size == 0) {
      throw new CustomException(ErrorCode.EMPTY_FILE);
    }
    if (size > purpose.getMaxSize().toBytes()) {
      throw new CustomException(ErrorCode.FILE_TOO_LARGE, "파일은 " + purpose.getMaxSize().toMegabytes() + "MB까지 올릴 수 있어요.");
    }
    FileType type = FileType.fromExtension(extension(originalName))
        .filter(purpose.getAllowedTypes()::contains)
        .orElseThrow(() -> new CustomException(ErrorCode.UNSUPPORTED_FILE_TYPE, supported(purpose)));
    if (!matches(type, file)) {
      throw new CustomException(ErrorCode.FILE_CONTENT_MISMATCH);
    }
    if (purpose == FilePurpose.EMOTICON_IMAGE) {
      emoticonImageValidator.validate(type, file);
    }
    return type;
  }

  private String extension(String originalName) {
    String extension = StringUtils.getFilenameExtension(originalName);
    return extension == null ? "" : extension.toLowerCase();
  }

  private String supported(FilePurpose purpose) {
    String names = String.join(", ", purpose.getAllowedTypes().stream().map(FileType::name).toList());
    return names + " 파일을 올릴 수 있어요.";
  }

  private boolean matches(FileType type, Path file) throws IOException {
    String head = head(file);
    return switch (type) {
      case JPG -> head.startsWith("\u00ff\u00d8\u00ff");
      case PNG -> head.startsWith("\u0089PNG\r\n\u001a\n");
      case GIF -> head.startsWith("GIF87a") || head.startsWith("GIF89a");
      case WEBP -> head.startsWith("RIFF") && head.startsWith("WEBP", 8);
      case PDF -> head.startsWith("%PDF-");
      case DOC, XLS, PPT, HWP -> head.startsWith(OLE);
      case DOCX -> hasEntry(file, "word/document.xml");
      case XLSX -> hasEntry(file, "xl/workbook.xml");
      case PPTX -> hasEntry(file, "ppt/presentation.xml");
      case HWPX -> hasEntry(file, "Contents/content.hpf");
    };
  }

  private String head(Path file) throws IOException {
    try (InputStream input = Files.newInputStream(file)) {
      return new String(input.readNBytes(HEAD_BYTES), StandardCharsets.ISO_8859_1);
    }
  }

  // 목차만 읽고 압축은 풀지 않는다
  private boolean hasEntry(Path file, String name) throws IOException {
    try (ZipFile zip = new ZipFile(file.toFile())) {
      ZipEntry entry = zip.getEntry(name);
      return entry != null;
    } catch (ZipException e) {
      return false;
    }
  }
}
