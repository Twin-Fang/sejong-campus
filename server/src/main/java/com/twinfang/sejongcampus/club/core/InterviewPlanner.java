package com.twinfang.sejongcampus.club.core;

import java.time.Instant;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/** 되는 시간에 맞춰 가장 많은 사람이 들어가게 면접 시간표를 짠다 */
public class InterviewPlanner {

  private final Map<UUID, List<Instant>> available;
  // 시간마다 남은 자리. 이미 알린 사람의 자리는 빼고 받는다
  private final Map<Instant, Integer> seats;
  private final Map<UUID, Instant> plan = new HashMap<>();

  private InterviewPlanner(Map<UUID, List<Instant>> available, Map<Instant, Integer> seats) {
    this.available = available;
    this.seats = seats;
  }

  /** 시간을 정하지 못한 사람은 결과에 없다 */
  public static Map<UUID, Instant> plan(Map<UUID, List<Instant>> available, Map<Instant, Integer> seats) {
    InterviewPlanner planner = new InterviewPlanner(available, seats);
    available.keySet().stream().sorted(Comparator.comparing((UUID id) -> available.get(id).size()).thenComparing(Comparator.naturalOrder()))
        .forEach(id -> planner.seat(id, new HashSet<>()));
    return planner.plan;
  }

  /** 자리가 찼으면 앉은 사람을 다른 시간으로 옮길 수 있는지 차례로 본다 */
  private boolean seat(UUID id, Set<Instant> tried) {
    for (Instant slot : available.get(id)) {
      if (seats.getOrDefault(slot, 0) <= 0 || !tried.add(slot)) {
        continue;
      }
      List<UUID> seated = plan.entrySet().stream().filter(it -> it.getValue().equals(slot)).map(Map.Entry::getKey).toList();
      if (seated.size() < seats.get(slot) || seated.stream().anyMatch(other -> seat(other, tried))) {
        plan.put(id, slot);
        return true;
      }
    }
    return false;
  }
}
