package com.twinfang.sejongcampus.game.core;

import java.text.Normalizer;
import java.util.regex.Pattern;

/** 돈이나 크레딧을 걸지 못하게 금액으로 읽히는 글을 찾는다. 웹의 lib/game.ts와 같다 */
public final class MoneyText {

  private static final Pattern MONEY = Pattern.compile("\\d[\\d,.]*\\s*(원|천|만|달러)|[십백천만억]\\s*원|크레딧|크래딧|₩|\\$");

  private MoneyText() {
  }

  public static boolean matches(String text) {
    return MONEY.matcher(Normalizer.normalize(text, Normalizer.Form.NFKC)).find();
  }
}
