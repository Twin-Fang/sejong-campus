package com.twinfang.sejongcampus.notice.core;

import java.util.regex.MatchResult;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

// 해마다 올라오는 공지를 제목으로 묶는 규칙. 고치면 맞힌 비율을 다시 재야 한다(#407)
@NoArgsConstructor(access = AccessLevel.PRIVATE)
public final class RecurringTitle {

  private static final int MIN_KEY_LENGTH = 4;
  private static final Pattern CALL = Pattern.compile(
      "모집|신청|접수|공모|선발|참가|참여|장학|경진|대회|챌린지|challenge|해커톤|채용|특강|캠프|인턴|추천", Pattern.CASE_INSENSITIVE);
  private static final Pattern NOT_CALL = Pattern.compile(
      "결과|합격|시상식|발표\\s*(안내|$)|수상|종료|취소|마감\\s*(안내|\\])|입찰|후기|선정자|배정|유의|졸업생 대상|자주 묻는|박람회|조교|강사|교원"
          + "|교수\\s*(?:초빙|채용)|계약직|교직원|행정인력");
  private static final Pattern BRACKETS_AND_NUMBERS = Pattern.compile("\\[[^\\]]*\\]|\\([^)]*\\)|【[^】]*】|\\d+");
  private static final Pattern NOISE = Pattern.compile("학년도|년도|학기|상반기|하반기|추가|재공고|연장|안내|공고|모집|신청|선발|마감|변경");
  private static final Pattern NOT_LETTER = Pattern.compile("[^가-힣A-Za-z]");
  // 화면 이름에서 빼는 것: 영어 제목, 괄호, 맨 앞의 해와 학기
  private static final Pattern ENGLISH_TAIL = Pattern.compile("\\s*/\\s*[A-Za-z].*$|\\s+[A-Z][a-z]+ [A-Za-z0-9 ,-]{12,}$");
  private static final Pattern BRACKETS = Pattern.compile("\\[[^\\]]*\\]|\\([^)]*\\)|\\uFEFF");
  private static final Pattern TERM = Pattern.compile("^\\d{2,4}(학년도|년도|년)?(\\s*-?\\s*[12]\\s*학기)?\\s*");

  // 이름이 같아도 이것이 다르면 다른 공지다: 유형(Ⅰ, Ⅱ), 차수, 분기, 반기, 학기
  private static final Pattern TYPE_OR_ROUND = Pattern.compile("[Ⅰ-Ⅻ]|\\d+(?=차|분기)|[상하](?=반기)");
  private static final Pattern SEMESTER = Pattern.compile("20\\d\\d\\s*-\\s*([12])(?!\\d)|([12])\\s*학기");

  // 학생이 신청할 것이 있는 글인지
  public static boolean isCall(String title) {
    return CALL.matcher(title).find() && !NOT_CALL.matcher(title).find();
  }

  // 해가 달라도 같은 공지면 같은 값. 이름이 너무 짧으면 다른 공지와 섞이므로 빈 값을 준다
  public static String key(String title) {
    String name = nameKey(title);
    return name.isEmpty() ? "" : name + "|" + variant(title);
  }

  private static String nameKey(String title) {
    String text = NOISE.matcher(BRACKETS_AND_NUMBERS.matcher(title).replaceAll("")).replaceAll("");
    String key = NOT_LETTER.matcher(text).replaceAll("");
    return key.length() < MIN_KEY_LENGTH ? "" : key;
  }

  public static boolean isSameNotice(String title, String other) {
    return isCall(title) && isCall(other) && !key(title).isEmpty() && key(title).equals(key(other));
  }

  private static String variant(String title) {
    String typeAndRound = TYPE_OR_ROUND.matcher(title).results().map(MatchResult::group).collect(Collectors.joining());
    Matcher semester = SEMESTER.matcher(title);
    if (!semester.find()) {
      return typeAndRound;
    }
    return typeAndRound + "-" + (semester.group(1) != null ? semester.group(1) : semester.group(2));
  }

  // 지난 해와 학기를 뺀 이름. 곧 올라올 공지를 지난해 것으로 읽지 않게 한다
  public static String name(String title) {
    String text = BRACKETS.matcher(ENGLISH_TAIL.matcher(title).replaceAll("")).replaceAll("").strip();
    return TERM.matcher(text).replaceFirst("");
  }
}
