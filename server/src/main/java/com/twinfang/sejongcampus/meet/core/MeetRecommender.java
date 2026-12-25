package com.twinfang.sejongcampus.meet.core;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/** 같은 사람들이 되는 이어진 칸을 묶어 많은 사람, 긴 시간, 이른 시간 순서로 추천한다 */
public final class MeetRecommender {

  private static final int MAX_RECOMMENDATIONS = 5;
  private static final int MIN_MEMBERS = 2;

  private MeetRecommender() {
  }

  public record Recommendation(MeetTime time, Set<UUID> memberIds) {
  }

  private record Span(LocalDate date, int startMinute, int endMinute, Set<UUID> memberIds) {

    private int length() {
      return endMinute - startMinute;
    }
  }

  /** 이미 시작한 칸은 추천하지 않는다 */
  public static List<Recommendation> recommend(MeetTable table, Map<UUID, Set<LocalDateTime>> slots, LocalDateTime now) {
    return table.dates().stream().flatMap(date -> findSpans(table, date, slots, now).stream())
        .sorted(Comparator.comparingInt((Span span) -> span.memberIds().size()).reversed()
            .thenComparing(Comparator.comparingInt(Span::length).reversed())
            .thenComparing(Span::date).thenComparing(Span::startMinute))
        .limit(MAX_RECOMMENDATIONS)
        .map(span -> new Recommendation(MeetTime.of(span.date(), span.startMinute(), span.endMinute()), span.memberIds()))
        .toList();
  }

  private static List<Span> findSpans(MeetTable table, LocalDate date, Map<UUID, Set<LocalDateTime>> slots, LocalDateTime now) {
    List<Span> spans = new ArrayList<>();
    for (LocalDateTime slot : table.slotsOf(date)) {
      Set<UUID> memberIds = slots.entrySet().stream().filter(entry -> entry.getValue().contains(slot))
          .map(Map.Entry::getKey).collect(Collectors.toSet());
      if (memberIds.size() < MIN_MEMBERS || slot.isBefore(now)) {
        continue;
      }
      int start = slot.getHour() * 60 + slot.getMinute();
      Span last = spans.isEmpty() ? null : spans.getLast();
      if (last != null && last.endMinute() == start && last.memberIds().equals(memberIds)) {
        spans.set(spans.size() - 1, new Span(date, last.startMinute(), start + MeetTable.SLOT_MINUTES, memberIds));
      } else {
        spans.add(new Span(date, start, start + MeetTable.SLOT_MINUTES, memberIds));
      }
    }
    return spans;
  }
}
