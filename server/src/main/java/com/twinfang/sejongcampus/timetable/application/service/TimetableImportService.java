package com.twinfang.sejongcampus.timetable.application.service;

import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisClient;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.timetable.application.dto.response.TimetablesResponse;
import com.twinfang.sejongcampus.timetable.infrastructure.entity.Timetable;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.TimetableRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

// 학교의 수강 내역에서 들은 정규 학기를 모두 시간표로 가져온다. 학교의 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Slf4j
@Service
@RequiredArgsConstructor
public class TimetableImportService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final String NAME = "들은 시간표";

  private final SchoolSessionService schoolSessionService;
  private final SisClient sisClient;
  private final TimetableRepository timetableRepository;
  private final TimetableService timetableService;

  // 이미 가져온 학기는 건너뛰고, 직접 만든 시간표는 그대로 둔다
  public TimetablesResponse importTaken(UUID memberId) {
    List<Timetable> imported = timetableRepository.findByMemberIdOrderByCreatedAt(memberId).stream()
        .filter(Timetable::isImported).toList();
    List<Timetable> found = schoolSessionService.call(memberId, session -> read(memberId, session, imported));
    // 개설 강의를 받지 못하는 학기가 있으면 시간표 화면을 열 수 없으므로 저장하기 전에 확인한다
    found.forEach(timetable -> timetableService.getLectures(timetableService.toTerm(timetable)));
    try {
      timetableRepository.saveAll(found);
    } catch (DataIntegrityViolationException e) {
      log.info("들은 시간표는 다른 요청이 먼저 가져왔다");
    }
    return timetableService.getTimetables(memberId);
  }

  private List<Timetable> read(UUID memberId, SisSession session, List<Timetable> imported) {
    return sisClient.getTakenTerms(session, Term.at(LocalDate.now(SEOUL))).stream()
        .filter(term -> term.isRegular() && imported.stream().noneMatch(timetable -> timetable.isFor(term)))
        .map(term -> new Timetable(memberId, term, NAME, sisClient.getLectureKeys(session, term), true))
        .filter(timetable -> !timetable.getLectureKeys().isEmpty())
        .toList();
  }
}
