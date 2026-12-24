package com.twinfang.sejongcampus.timetable.core;

import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.ToDoubleFunction;
import java.util.stream.Collectors;
import java.util.stream.Stream;

// 겹치지 않는 시간표를 만든다. 겹침과 학점은 정확해야 해서 AI가 아니라 계산으로 한다
public class TimetablePlanner {

  private static final int RESULT_LIMIT = 8;
  private static final int BEAM_WIDTH = 400;
  // 분반이 많은 과목이 겹쳐도 서버를 오래 붙잡지 않게 한다
  private static final int VISIT_LIMIT = 200_000;

  private final WizardCondition condition;
  private final ToDoubleFunction<Lecture> rating;
  private int visits;

  public TimetablePlanner(WizardCondition condition, ToDoubleFunction<Lecture> rating) {
    this.condition = condition;
    this.rating = rating;
  }

  // required는 과목마다의 분반이고 모두 넣는다. optional은 앞에 있는 과목부터 학점이 남을 때만 넣는다
  public List<List<Lecture>> plan(List<List<Lecture>> required, List<List<Lecture>> optional) {
    List<List<Lecture>> plans = new ArrayList<>();
    collect(fewestFirst(required), 0, List.of(), plans, BEAM_WIDTH);
    for (List<Lecture> course : optional) {
      List<Lecture> sections = allowed(course);
      List<List<Lecture>> current = plans;
      List<List<Lecture>> next = new ArrayList<>(current);
      current.forEach(plan -> sections.stream().filter(lecture -> fits(plan, lecture)).forEach(lecture -> next.add(append(plan, lecture))));
      plans = best(next, BEAM_WIDTH);
    }
    return pickDifferent(best(plans.stream().filter(plan -> !plan.isEmpty()
        && credits(plan).compareTo(BigDecimal.valueOf(condition.minCredits())) >= 0).toList(), BEAM_WIDTH));
  }

  public boolean isPossible(List<List<Lecture>> required) {
    List<List<Lecture>> found = new ArrayList<>();
    collect(fewestFirst(required), 0, List.of(), found, 1);
    return !found.isEmpty();
  }

  private void collect(List<List<Lecture>> courses, int index, List<Lecture> plan, List<List<Lecture>> found, int limit) {
    if (index == courses.size()) {
      found.add(plan);
      return;
    }
    for (Lecture lecture : courses.get(index)) {
      if (found.size() >= limit || ++visits > VISIT_LIMIT) {
        return;
      }
      if (fits(plan, lecture)) {
        collect(courses, index + 1, append(plan, lecture), found, limit);
      }
    }
  }

  private List<List<Lecture>> fewestFirst(List<List<Lecture>> courses) {
    return courses.stream().map(this::allowed).sorted(Comparator.comparingInt(List::size)).toList();
  }

  // 별점이 높은 분반부터 본다. 시간이 정해지지 않은 강의는 겹치는지 알 수 없어 온라인 강의만 넣는다
  private List<Lecture> allowed(List<Lecture> sections) {
    return sections.stream().filter(lecture -> !lecture.slots().isEmpty() || !lecture.onlineType().isEmpty())
        .filter(condition::allows).sorted(Comparator.comparingDouble(rating).reversed()).toList();
  }

  private boolean fits(List<Lecture> plan, Lecture lecture) {
    return plan.stream().noneMatch(lecture::conflictsWith)
        && credits(plan).add(lecture.credits()).compareTo(BigDecimal.valueOf(condition.maxCredits())) <= 0;
  }

  private List<List<Lecture>> best(List<List<Lecture>> plans, int limit) {
    return plans.stream().map(plan -> Map.entry(score(plan), plan))
        .sorted(Map.Entry.<Double, List<Lecture>>comparingByKey().reversed()).limit(limit).map(Map.Entry::getValue).toList();
  }

  // 학점을 채우고, 별점이 높고, 비는 시간이 짧고, 한 과목만 들으러 나오는 날이 적을수록 좋다
  private double score(List<Lecture> plan) {
    double score = credits(plan).doubleValue() * 2 + plan.stream().mapToDouble(rating).average().orElse(0) * 2;
    for (List<Slot> day : byDay(plan).values()) {
      score -= 1;
      if (day.size() == 1) {
        score -= 1;
      }
      for (int i = 1; i < day.size(); i++) {
        int gap = minutes(day.get(i).start()) - minutes(day.get(i - 1).end());
        // 학교의 연강은 쉬는 시간 없이 이어 적혀 있다
        score -= gap < 30 ? (condition.avoidBackToBack() ? 3 : 0) : gap / 60.0;
      }
    }
    return score;
  }

  // 한 분반만 다른 시간표가 줄지어 나오지 않게, 앞의 것과 수업 시간이 충분히 다른 것부터 고른다
  private List<List<Lecture>> pickDifferent(List<List<Lecture>> plans) {
    List<List<Lecture>> picked = new ArrayList<>();
    for (double limit : new double[] {0.6, 0.85, 0.999}) {
      for (List<Lecture> plan : plans) {
        if (picked.size() < RESULT_LIMIT && picked.stream().allMatch(other -> similarity(plan, other) <= limit)) {
          picked.add(plan);
        }
      }
    }
    return picked;
  }

  private double similarity(List<Lecture> plan, List<Lecture> other) {
    Set<String> mine = marks(plan);
    Set<String> both = new HashSet<>(mine);
    both.retainAll(marks(other));
    Set<String> all = new HashSet<>(mine);
    all.addAll(marks(other));
    return (double) both.size() / all.size();
  }

  private Set<String> marks(List<Lecture> plan) {
    return plan.stream().flatMap(lecture -> lecture.slots().isEmpty() ? Stream.of(lecture.courseNumber())
        : lecture.slots().stream().map(slot -> lecture.courseNumber() + slot.day() + slot.start())).collect(Collectors.toSet());
  }

  public static Map<String, List<Slot>> byDay(List<Lecture> plan) {
    return plan.stream().flatMap(lecture -> lecture.slots().stream()).sorted(Comparator.comparing(Slot::start))
        .collect(Collectors.groupingBy(Slot::day));
  }

  public static int minutes(String time) {
    return Integer.parseInt(time.substring(0, 2)) * 60 + Integer.parseInt(time.substring(3));
  }

  public static BigDecimal credits(List<Lecture> plan) {
    return plan.stream().map(Lecture::credits).reduce(BigDecimal.ZERO, BigDecimal::add);
  }

  private static List<Lecture> append(List<Lecture> plan, Lecture lecture) {
    List<Lecture> next = new ArrayList<>(plan);
    next.add(lecture);
    return next;
  }
}
