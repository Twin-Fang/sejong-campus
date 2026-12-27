package com.twinfang.sejongcampus.promotion.core;

import com.twinfang.sejongcampus.member.core.AdmissionYear;
import java.text.Normalizer;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** 받은 학생을 모두에게 보일 때의 이름: "24학번 컴퓨터공학과 이*준" */
public final class WinnerName {

  private WinnerName() {
  }

  public static String of(String studentId, String major, String name) {
    String year = AdmissionYear.of(studentId);
    return Stream.of(year.isEmpty() ? "" : year + "학번", major == null ? "" : major.strip(), mask(name))
        .filter(it -> !it.isEmpty())
        .collect(Collectors.joining(" "));
  }

  /** 두 글자는 첫 글자만, 세 글자부터는 첫 글자와 끝 글자만 남긴다. 한 글자는 모두 가린다 */
  public static String mask(String name) {
    int[] letters = Normalizer.normalize(name == null ? "" : name, Normalizer.Form.NFC).codePoints()
        .filter(it -> !Character.isWhitespace(it) && !Character.isSpaceChar(it)).toArray();
    if (letters.length < 2) {
      return "*";
    }
    String first = Character.toString(letters[0]);
    return letters.length == 2 ? first + "*" : first + "*".repeat(letters.length - 2) + Character.toString(letters[letters.length - 1]);
  }
}
