package com.twinfang.sejongcampus.common.core;

import java.text.Normalizer;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

/** 검색에서 두 글을 견주는 규칙. 띄어쓰기, 기호, 대소문자, 로마 숫자의 차이를 없앤다 */
public final class SearchText {

  private static final Pattern THREE = Pattern.compile("(?<![a-z])iii(?![a-z])");
  private static final Pattern TWO = Pattern.compile("(?<![a-z])ii(?![a-z])");
  private static final Pattern FOUR = Pattern.compile("(?<![a-z])iv(?![a-z])");
  // I는 영어 문장과 i5 같은 이름에도 있어 다른 말 바로 뒤에 혼자 있을 때만 숫자로 본다
  private static final Pattern ONE = Pattern.compile("([가-힣][\\s(-]*|[a-z]{2}\\s+)i(?![a-z0-9'’-]|[/&][a-z])");
  // C++와 C#을 C와 가리려고 영어 뒤의 +와 #은 남긴다
  private static final Pattern LOOSE_SIGN = Pattern.compile("(?<![a-z]|[a-z]\\+)[+#]");
  private static final Pattern SPACE = Pattern.compile("\\s+");
  // |는 과목 이름과 교수 이름처럼 다른 값을 이어 붙인 자리다
  private static final Pattern OTHERS = Pattern.compile(
      "[^a-z0-9+#|\\u00c0-\\u04ff\\u1100-\\u11ff\\u3040-\\u30ff\\u4e00-\\u9fff\\uac00-\\ud7a3]+");
  private static final Pattern NEEDLESS_SPACE = Pattern.compile("(?<![0-9]) | (?![0-9])");
  private static final Pattern SINGLE_LETTER_END = Pattern.compile("(.*[^a-z])?[a-z]");

  private SearchText() {
  }

  // DB의 search_text 함수와 결과가 같아야 한다. 한쪽을 고치면 다른 쪽도 고친다
  public static String normalize(String value) {
    return removeOthers(unifySigns(value));
  }

  // 로마 숫자는 앞말을 봐야 알 수 있어 나누기 전에 바꾼다
  public static List<String> toWords(String query) {
    return SPACE.splitAsStream(unifySigns(query).replace('|', ' '))
        .map(SearchText::removeOthers)
        .filter(word -> !word.isEmpty())
        .toList();
  }

  /** normalize한 글에서 이 낱말을 찾는 정규식. PostgreSQL과 Java에서 뜻이 같은 문법만 쓴다 */
  public static String toPattern(String word) {
    if (word.equals("i")) {
      return "i|" + toPattern("1");
    }
    // "프로그래밍 2"의 2가 학수번호나 연도에 든 2와 맞지 않게 한다
    if (word.length() == 1 && Character.isDigit(word.charAt(0))) {
      return "(?<![0-9])" + word + "(?![0-9])";
    }
    String escaped = word.replace("+", "\\+");
    return SINGLE_LETTER_END.matcher(word).matches() ? escaped + "(?![+#])" : escaped;
  }

  private static String unifySigns(String value) {
    String text = Normalizer.normalize(replaceRomanSigns(value), Normalizer.Form.NFKC).toLowerCase(Locale.ROOT);
    text = THREE.matcher(text).replaceAll("3");
    text = TWO.matcher(text).replaceAll("2");
    text = FOUR.matcher(text).replaceAll("4");
    text = ONE.matcher(text).replaceAll("$11");
    return LOOSE_SIGN.matcher(text).replaceAll(" ");
  }

  // 숫자 사이에는 빈칸을 하나 남겨 "아이폰 7 128GB"의 7과 128이 한 숫자가 되지 않게 한다
  private static String removeOthers(String text) {
    return NEEDLESS_SPACE.matcher(OTHERS.matcher(text).replaceAll(" ")).replaceAll("");
  }

  private static String replaceRomanSigns(String value) {
    return value.replace('Ⅰ', '1').replace('Ⅱ', '2').replace('Ⅲ', '3').replace('Ⅳ', '4')
        .replace('ⅰ', '1').replace('ⅱ', '2').replace('ⅲ', '3').replace('ⅳ', '4');
  }
}
