package com.twinfang.sejongcampus.timetable.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.space.core.SpaceDay;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.TextStyle;
import java.util.List;
import java.util.Locale;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 수업이 있는 날과 수업이 시작하는 시각 */
@Service
@RequiredArgsConstructor
public class ClassTimeService {

  /** 학교는 수업 10분 전부터 전자출결을 받는다. 시작하고 5분까지는 출석, 15분까지는 지각이다 */
  public static final int ATTENDANCE_OPENS_MINUTES = 10;
  private static final int ATTENDANCE_CLOSES_MINUTES = 15;

  // 수업은 늘 16주다. 화요일에 개강하면 16주 뒤 월요일에 종강한다
  private static final int TERM_WEEKS = 16;

  private final SettingService settingService;

  /** 관리자가 정한 개강일부터 종강일까지이고 공휴일이 아닌 날 */
  public boolean isClassDay(LocalDate date) {
    return isInTerm(date) && !SpaceDay.isHoliday(date);
  }

  /** 개강일부터 16주 동안. 관리자가 정하지 않았으면 학기 중이 아닌 것으로 본다 */
  public boolean isInTerm(LocalDate date) {
    boolean first = "10".equals(Term.at(date).code());
    return settingService.getDate(first ? SettingDefinition.TERM_FIRST_START : SettingDefinition.TERM_SECOND_START)
        .filter(start -> !date.isBefore(start) && date.isBefore(start.plusWeeks(TERM_WEEKS))).isPresent();
  }

  /** 그 요일에 이 강의가 시작하는 시각. 연강은 쉬는 시간 없이 나눠 적혀 있어 첫 시간만 센다 */
  public List<LocalDateTime> findStarts(Lecture lecture, LocalDate date) {
    List<Slot> slots = findSlots(lecture, date);
    return slots.stream().filter(slot -> slots.stream().noneMatch(before -> before.end().equals(slot.start())))
        .map(slot -> date.atTime(LocalTime.parse(slot.start()))).toList();
  }

  /** 그 요일에 이 강의가 있는 시간 */
  public List<Slot> findSlots(Lecture lecture, LocalDate date) {
    String day = date.getDayOfWeek().getDisplayName(TextStyle.SHORT, Locale.KOREAN);
    return lecture.slots().stream().filter(slot -> slot.day().equals(day)).toList();
  }

  /** 이 시각부터는 출석할 수 없다 */
  public LocalDateTime attendanceClosesAt(LocalDateTime start) {
    return start.plusMinutes(ATTENDANCE_CLOSES_MINUTES);
  }

  public boolean isAttendable(LocalDateTime start, LocalDateTime now) {
    return !now.isBefore(start.minusMinutes(ATTENDANCE_OPENS_MINUTES)) && now.isBefore(attendanceClosesAt(start));
  }
}
