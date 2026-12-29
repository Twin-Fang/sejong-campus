package com.twinfang.sejongcampus.quiz.application.service;

import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository.PlayerRow;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** 방에 보일 이름. 실명 방에서 이름이 같으면 학과를, 그래도 같으면 학번 앞 두 자리를 붙인다 */
final class QuizNames {

  /** detail은 이름이 같은 사람이 없으면 null이다 */
  record DisplayName(String name, String detail) {

    String full() {
      return detail == null ? name : name + " (" + detail + ")";
    }
  }

  private QuizNames() {
  }

  /** masked면 로그인하지 않은 사람에게 주는 것이라 실명을 성만 남기고 가린다. 참여자 id마다의 이름을 준다 */
  static Map<UUID, DisplayName> decide(List<PlayerRow> players, boolean nicknameAllowed, boolean masked) {
    Map<String, Long> names = count(players, PlayerRow::name);
    Map<String, Long> namesWithMajor = count(players, QuizNames::nameWithMajor);
    return players.stream().collect(Collectors.toMap(PlayerRow::id, it -> {
      if (nicknameAllowed) {
        return new DisplayName(it.name(), null);
      }
      if (masked) {
        return new DisplayName(it.name().substring(0, 1) + "*".repeat(it.name().length() - 1), null);
      }
      if (names.get(it.name()) == 1) {
        return new DisplayName(it.name(), null);
      }
      String admission = namesWithMajor.get(nameWithMajor(it)) == 1 && it.major() != null ? null : it.admission() + "학번";
      return new DisplayName(it.name(), Stream.of(it.major(), admission).filter(Objects::nonNull).collect(Collectors.joining(" ")));
    }));
  }

  private static String nameWithMajor(PlayerRow player) {
    return player.name() + "/" + player.major();
  }

  private static Map<String, Long> count(List<PlayerRow> players, Function<PlayerRow, String> key) {
    return players.stream().collect(Collectors.groupingBy(key, Collectors.counting()));
  }
}
