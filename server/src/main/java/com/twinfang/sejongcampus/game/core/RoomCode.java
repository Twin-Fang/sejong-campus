package com.twinfang.sejongcampus.game.core;

import java.security.SecureRandom;
import java.util.stream.Collectors;

/** 말로 불러 주고 손으로 적는 네 글자 방 코드 */
public final class RoomCode {

  // 비슷하게 보이는 0과 O, 1과 I와 L은 뺀다
  private static final String LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
  private static final int LENGTH = 4;
  private static final SecureRandom RANDOM = new SecureRandom();

  private RoomCode() {
  }

  public static String create() {
    return RANDOM.ints(LENGTH, 0, LETTERS.length()).mapToObj(i -> String.valueOf(LETTERS.charAt(i))).collect(Collectors.joining());
  }
}
