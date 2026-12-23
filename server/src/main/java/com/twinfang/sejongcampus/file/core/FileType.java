package com.twinfang.sejongcampus.file.core;

import java.util.Arrays;
import java.util.Optional;
import java.util.Set;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum FileType {

  JPG("image/jpeg", Set.of("jpg", "jpeg")),
  PNG("image/png", Set.of("png")),
  GIF("image/gif", Set.of("gif")),
  WEBP("image/webp", Set.of("webp")),
  PDF("application/pdf", Set.of("pdf")),
  DOC("application/msword", Set.of("doc")),
  DOCX("application/vnd.openxmlformats-officedocument.wordprocessingml.document", Set.of("docx")),
  XLS("application/vnd.ms-excel", Set.of("xls")),
  XLSX("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", Set.of("xlsx")),
  PPT("application/vnd.ms-powerpoint", Set.of("ppt")),
  PPTX("application/vnd.openxmlformats-officedocument.presentationml.presentation", Set.of("pptx")),
  HWP("application/x-hwp", Set.of("hwp")),
  HWPX("application/hwp+zip", Set.of("hwpx"));

  private final String contentType;
  private final Set<String> extensions;

  public static Optional<FileType> fromExtension(String extension) {
    return Arrays.stream(values()).filter(type -> type.extensions.contains(extension)).findFirst();
  }

  public String extension() {
    return name().toLowerCase();
  }

  public boolean isImage() {
    return contentType.startsWith("image/");
  }
}
