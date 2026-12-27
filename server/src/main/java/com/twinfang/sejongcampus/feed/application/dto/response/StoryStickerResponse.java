package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.feed.core.StickerType;
import java.util.List;
import java.util.UUID;

/**
 * 스토리에 얹은 스티커. 먼저 온 것 위에 나중 것을 그린다. x와 y는 가운데이고 width, height와 함께 사진에 대한 비율이다.
 * answered는 내가 답했는지, myValue는 내가 고른 보기의 순서나 막대의 값이다. result는 볼 수 있을 때만 있다
 */
public record StoryStickerResponse(UUID id, StickerType type, double x, double y, double width, double height, double rotation, int style,
    Mention mention, String text, String url, String emoji, List<String> options, boolean answered, Integer myValue, Result result) {

  /** 언급한 친구. me면 내 이름을 뺄 수 있다 */
  public record Mention(UUID memberId, String name, boolean me) {
  }

  /** count는 답한 수, optionCounts는 설문의 보기마다 고른 수, average는 이모지 막대의 평균이다. 막대에 답한 학생이 없으면 average가 null이다 */
  public record Result(int count, List<Integer> optionCounts, Double average) {
  }

  public StoryStickerResponse withAnswers(boolean answered, Integer myValue, Result result) {
    return new StoryStickerResponse(id, type, x, y, width, height, rotation, style, mention, text, url, emoji, options, answered, myValue, result);
  }
}
