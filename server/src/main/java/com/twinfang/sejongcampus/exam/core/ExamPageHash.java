package com.twinfang.sejongcampus.exam.core;

import java.util.BitSet;

/** 글자가 적거나 그림 파일이면 text가 null이다 */
public record ExamPageHash(int page, byte[] image, byte[] text) {

  public static final int BYTES = 32;
  // #1244에서 잰 값. 캡처하거나 압축한 같은 쪽은 12까지, 다른 시험지는 38부터 달랐다
  private static final int MAX_IMAGE_DISTANCE = 24;
  private static final int MAX_TEXT_DISTANCE = 40;

  public boolean isSimilar(ExamPageHash other) {
    return distance(image, other.image) <= MAX_IMAGE_DISTANCE
        || text != null && other.text != null && distance(text, other.text) <= MAX_TEXT_DISTANCE;
  }

  private static int distance(byte[] one, byte[] other) {
    BitSet different = BitSet.valueOf(one);
    different.xor(BitSet.valueOf(other));
    return different.cardinality();
  }
}
