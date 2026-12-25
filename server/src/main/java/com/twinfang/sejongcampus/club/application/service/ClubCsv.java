package com.twinfang.sejongcampus.club.application.service;

import java.util.List;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** 운영진과 관리자가 내려받는 CSV 파일 */
public record ClubCsv(String name, String content) {

  public static ClubCsv of(String name, List<String> header, List<List<String>> rows) {
    // BOM이 있어야 엑셀이 한글을 깨뜨리지 않는다
    return new ClubCsv(name, Stream.concat(Stream.of(header), rows.stream()).map(ClubCsv::toLine).collect(Collectors.joining("", "\uFEFF", "")));
  }

  private static String toLine(List<String> cells) {
    return cells.stream().map(ClubCsv::toCell).collect(Collectors.joining(",", "", "\r\n"));
  }

  // =, +, -, @로 시작하면 엑셀이 수식으로 실행하므로 앞에 작은따옴표를 붙인다
  private static String toCell(String text) {
    String cell = text == null ? "" : text;
    String safe = cell.matches("(?s)\\s*[=+\\-@].*") ? "'" + cell : cell;
    return "\"" + safe.replace("\"", "\"\"") + "\"";
  }
}
