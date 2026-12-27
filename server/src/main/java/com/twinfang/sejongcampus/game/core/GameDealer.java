package com.twinfang.sejongcampus.game.core;

import com.twinfang.sejongcampus.game.core.GameResult.Food;
import com.twinfang.sejongcampus.game.core.GameResult.Ladder;
import com.twinfang.sejongcampus.game.core.GameResult.Lunch;
import com.twinfang.sejongcampus.game.core.GameResult.Wheel;
import com.twinfang.sejongcampus.game.core.GameSetup.WheelItem;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.stream.IntStream;

/** 결과를 무작위로 정한다 */
public final class GameDealer {

  public static final String PASS = "통과";
  private static final int REEL_SIZE = 32;
  private static final int REEL_INDEX = 30;
  private static final int LADDER_ROWS = 9;
  private static final SecureRandom RANDOM = new SecureRandom();

  private GameDealer() {
  }

  public static GameResult lunch(List<Food> foods) {
    List<Food> order = new ArrayList<>(foods);
    Collections.shuffle(order, RANDOM);
    int picked = RANDOM.nextInt(order.size());
    // 고르게 섞은 차례를 되풀이하되 멈출 자리에 고른 음식이 오게 한다
    int offset = Math.floorMod(picked - REEL_INDEX, order.size());
    List<Food> reel = IntStream.range(0, REEL_SIZE).mapToObj(i -> order.get((i + offset) % order.size())).toList();
    Food food = order.get(picked);
    return new GameResult(food.name(), food.detail(), new Lunch(reel, REEL_INDEX), null, null);
  }

  public static GameResult wheel(List<WheelItem> items) {
    int left = RANDOM.nextInt(items.stream().mapToInt(WheelItem::weight).sum());
    int index = 0;
    while (left >= items.get(index).weight()) {
      left -= items.get(index++).weight();
    }
    // 칸의 경계에 멈춰 어느 쪽인지 헷갈리지 않게 가운데 쪽에 멈춘다
    return new GameResult(items.get(index).name(), "", null, null, new Wheel(items, index, RANDOM.nextDouble(0.18, 0.82)));
  }

  /** 사다리의 모양만으로는 결과가 고르지 않아서, 아래에 놓이는 결과의 자리를 고르게 섞는다 */
  public static GameResult ladder(List<String> names, List<String> outcomes) {
    List<List<Integer>> rungs;
    do {
      rungs = drawRungs(names.size());
    } while (!isConnected(rungs, names.size()));
    List<String> placed = new ArrayList<>(outcomes);
    Collections.shuffle(placed, RANDOM);
    List<List<Integer>> drawn = rungs;
    List<Integer> ends = IntStream.range(0, names.size()).mapToObj(i -> follow(drawn, i)).toList();
    List<Integer> hits = IntStream.range(0, names.size()).boxed().filter(i -> !placed.get(ends.get(i)).equals(PASS)).toList();
    int first = hits.isEmpty() ? 0 : hits.getFirst();
    String detail = placed.get(ends.get(first)) + (hits.size() > 1 ? " 외 " + (hits.size() - 1) + "명" : "");
    return new GameResult(names.get(first), detail, null, new Ladder(names, drawn, placed, ends), null);
  }

  private static List<List<Integer>> drawRungs(int size) {
    double chance = size == 2 ? 0.6 : 0.45;
    List<List<Integer>> rungs = new ArrayList<>();
    for (int row = 0; row < LADDER_ROWS; row++) {
      for (int column = 0; column < size - 1; column++) {
        // 옆 칸과 이어지면 어디로 갈지 알 수 없다
        if (!rungs.contains(List.of(row, column - 1)) && RANDOM.nextDouble() < chance) {
          rungs.add(List.of(row, column));
        }
      }
    }
    return rungs;
  }

  private static boolean isConnected(List<List<Integer>> rungs, int size) {
    return IntStream.range(0, size - 1).allMatch(column -> rungs.stream().anyMatch(rung -> rung.get(1) == column));
  }

  private static int follow(List<List<Integer>> rungs, int start) {
    int column = start;
    for (int row = 0; row < LADDER_ROWS; row++) {
      if (rungs.contains(List.of(row, column))) {
        column++;
      } else if (rungs.contains(List.of(row, column - 1))) {
        column--;
      }
    }
    return column;
  }
}
