package com.twinfang.sejongcampus.common.core;

import java.util.stream.Collectors;
import java.util.stream.Stream;

/** 엑셀로 여는 CSV 파일의 글 */
public final class CsvText {

  private CsvText() {
  }

  public static String toLine(String... cells) {
    return Stream.of(cells).map(CsvText::toCell).collect(Collectors.joining(",", "", "\r\n"));
  }

  // BOM이 있어야 엑셀이 한글을 깨뜨리지 않는다
  public static String toFile(Stream<String> lines) {
    return lines.collect(Collectors.joining("", "\uFEFF", ""));
  }

  // =, +, -, @로 시작하면 엑셀이 수식으로 실행하므로 앞에 작은따옴표를 붙인다
  private static String toCell(String text) {
    String cell = text == null ? "" : text;
    String safe = cell.matches("(?s)\\s*[=+\\-@].*") ? "'" + cell : cell;
    return "\"" + safe.replace("\"", "\"\"") + "\"";
  }
}
