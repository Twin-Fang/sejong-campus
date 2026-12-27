package com.twinfang.sejongcampus.game.core;

import com.twinfang.sejongcampus.game.core.GameSetup.WheelItem;
import java.util.List;

/**
 * 서버가 정한 결과. 그 게임의 것만 있고 나머지는 null이다. 화면은 이 결과까지 움직여 보일 뿐이다.
 * title은 나온 것, detail은 그 아래 적을 말(음식의 종류나 식당, 사다리의 결과)이고 룰렛이면 비어 있다
 */
public record GameResult(String title, String detail, Lunch lunch, Ladder ladder, Wheel wheel) {

  /** 차례로 도는 음식과 멈출 자리 */
  public record Lunch(List<Food> reel, int index) {
  }

  /** imageUrl이 있으면 그 그림을, 없으면 art의 그림을, 둘 다 없으면 뚜껑 덮은 접시를 tone번째 색으로 보인다 */
  public record Food(String name, String detail, String art, String imageUrl, int tone) {
  }

  /**
   * rungs는 [줄, 칸]이고 칸과 그 오른쪽 칸을 잇는다. 줄은 위에서부터 0~8이다. outcomes는 아래에 놓인 순서이고,
   * ends는 names의 순서대로 도착한 자리다
   */
  public record Ladder(List<String> names, List<List<Integer>> rungs, List<String> outcomes, List<Integer> ends) {
  }

  /** at은 멈춘 칸 안의 자리(0~1)다 */
  public record Wheel(List<WheelItem> items, int index, double at) {
  }
}
