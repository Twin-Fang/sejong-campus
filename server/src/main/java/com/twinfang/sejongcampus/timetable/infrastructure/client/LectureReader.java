package com.twinfang.sejongcampus.timetable.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import com.twinfang.sejongcampus.timetable.infrastructure.entity.LectureSnapshot;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.LectureSnapshotRepository;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Component;

// 학교가 로그인 없이 공개하는 학부 개설 강의를 읽고, 학교에 연결하지 못하면 마지막으로 저장한 강의를 준다
@Slf4j
@Component
@RequiredArgsConstructor
public class LectureReader {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final String UNDERGRADUATE = "20";
  // 예: 월수09:00-10:30,금13:00-14:00
  private static final Pattern SLOT = Pattern.compile("([월화수목금토일]+)(\\d{1,2}:\\d{2})-(\\d{1,2}:\\d{2})");

  private final SejongPublicData publicData;
  private final LectureSnapshotRepository snapshotRepository;

  // 라이브러리는 학교에 연결하지 못해도 빈 목록을 주므로, 비어 있으면 다음에 다시 묻는다
  @Cacheable(cacheNames = "lectures", unless = "#result.isEmpty()")
  public List<Lecture> getLectures(Term term) {
    // 지난 학기의 강의는 바뀌지 않아 저장한 것이 있으면 학교에 묻지 않는다
    if (term.compareTo(Term.at(LocalDate.now(SEOUL))) < 0) {
      List<Lecture> saved = getSaved(term);
      if (!saved.isEmpty()) {
        return saved;
      }
    }
    List<Lecture> lectures = publicData.lectures(UNDERGRADUATE, String.valueOf(term.year()), term.code(), "", "", "").stream()
        .map(this::toLecture)
        .toList();
    if (lectures.isEmpty()) {
      log.warn("학교에서 {}년 {} 강의를 받지 못해 저장한 강의를 쓴다", term.year(), term.name());
      return getSaved(term);
    }
    save(new LectureSnapshot(term, lectures));
    return lectures;
  }

  private List<Lecture> getSaved(Term term) {
    return snapshotRepository.findById(LectureSnapshot.idOf(term)).map(LectureSnapshot::getLectures).orElse(List.of());
  }

  private void save(LectureSnapshot snapshot) {
    try {
      snapshotRepository.save(snapshot);
    } catch (DataIntegrityViolationException e) {
      // 그 학기를 처음 저장할 때 다른 요청이 먼저 같은 강의를 저장했다
      log.info("{} 강의는 다른 요청이 먼저 저장했다", snapshot.getTerm());
    }
  }

  private Lecture toLecture(kr.suhsaechan.sejongpeia.publicdata.model.Lecture lecture) {
    return new Lecture(String.join("-", lecture.getCourseNumber(), lecture.getSection(), lecture.getDepartmentCode()),
        lecture.getCourseNumber(), lecture.getSection(), text(lecture.getName()), text(lecture.getCourseTypeName()),
        new BigDecimal(text(lecture.getCredits())), text(lecture.getDepartmentName()), text(lecture.getGradeLevel()),
        text(lecture.getInstructor()), text(lecture.getRoom()), toSlots(text(lecture.getSchedule())),
        text(lecture.getDomainName()), text(lecture.getRemark()), extra(lecture, "CYBER_TYPE_CD_NM"), extra(lecture, "INTERNSHIP_TYPE_CD_NM"));
  }

  private String extra(kr.suhsaechan.sejongpeia.publicdata.model.Lecture lecture, String field) {
    return lecture.getExtra() == null ? "" : text(lecture.getExtra().get(field));
  }

  private List<Slot> toSlots(String schedule) {
    return SLOT.matcher(schedule).results()
        .flatMap(match -> Stream.of(match.group(1).split(""))
            .map(day -> new Slot(day, toTime(match.group(2)), toTime(match.group(3)))))
        .toList();
  }

  private String toTime(String value) {
    return value.length() == 4 ? "0" + value : value;
  }

  private String text(String value) {
    return Optional.ofNullable(value).orElse("").strip();
  }
}
