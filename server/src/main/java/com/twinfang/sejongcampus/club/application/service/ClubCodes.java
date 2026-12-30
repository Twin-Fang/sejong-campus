package com.twinfang.sejongcampus.club.application.service;

import java.security.SecureRandom;
import java.util.Locale;
import java.util.stream.Collectors;

/** 넘기기와 초대에 쓰는 코드 */
public final class ClubCodes {

  // 헷갈리는 0, O, 1, I, L은 뺀다
  private static final String LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
  private static final int LENGTH = 8;
  private static final SecureRandom RANDOM = new SecureRandom();

  private ClubCodes() {
  }

  public static String create() {
    return RANDOM.ints(LENGTH, 0, LETTERS.length())
        .mapToObj(index -> String.valueOf(LETTERS.charAt(index))).collect(Collectors.joining());
  }

  public static String normalize(String code) {
    return code.strip().toUpperCase(Locale.ROOT);
  }
}
