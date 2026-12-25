package com.twinfang.sejongcampus.timetable.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.coursealias.application.service.SearchQueryService;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.timetable.application.dto.request.TimetableRequest;
import com.twinfang.sejongcampus.timetable.application.dto.response.LectureSearchResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.TimetablesResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.TimetablesResponse.Attending;
import com.twinfang.sejongcampus.timetable.application.dto.response.TimetablesResponse.TimetableResponse;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import com.twinfang.sejongcampus.timetable.infrastructure.entity.Timetable;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.TimetableRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Function;
import java.util.function.Predicate;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 학교의 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Service
@RequiredArgsConstructor
public class TimetableService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int SEARCH_LIMIT = 300;
  private static final int TIMETABLE_LIMIT = 10;

  private final LectureReader lectureReader;
  private final TimetableRepository timetableRepository;
  private final MemberService memberService;
  private final ClassTimeService classTimeService;
  private final CourseReviewRepository reviewRepository;
  private final SearchQueryService searchQueryService;

  // 정렬하면서 다시 계산하지 않게 검색 순서를 함께 둔다
  private record Found(Lecture lecture, int order) {
  }

  // 찾는 말이 없으면 내 학과의 강의를 보여 준다. 띄어 쓴 말은 모두 들어 있어야 한다
  public LectureSearchResponse search(UUID memberId, int year, String termCode, String query, int limit) {
    String major = Objects.requireNonNullElse(memberService.getMember(memberId).getMajor(), "");
    SearchQuery searchQuery = searchQueryService.parse(query.isBlank() ? major : query);
    Predicate<String> matches = SearchQuery.matcher(searchQuery.patterns());
    Predicate<String> matchesLiterally = SearchQuery.matcher(searchQuery.literals());
    List<Lecture> found = getLectures(getTerm(year, termCode)).stream()
        .flatMap(lecture -> {
          String text = SearchText.normalize(String.join("|", lecture.name(), lecture.instructor(), lecture.department(),
              lecture.courseNumber(), lecture.category()));
          if (!matches.test(text)) {
            return Stream.empty();
          }
          // 적은 글자가 그대로 있는 강의를 별칭으로 찾은 강의보다, 과목 이름이 맞는 강의를 학과나 교수만 맞는 강의보다 먼저 보여 준다
          String name = SearchText.normalize(lecture.name());
          int order = matchesLiterally.test(text) ? (matchesLiterally.test(name) ? 0 : 1) : (matches.test(name) ? 2 : 3);
          return Stream.of(new Found(lecture, order));
        })
        .sorted(Comparator.comparingInt(Found::order)
            .thenComparing(Found::lecture, Comparator.comparing((Lecture lecture) -> !lecture.department().equals(major))
                .thenComparing(Lecture::name).thenComparing(Lecture::department).thenComparing(Lecture::section)))
        .map(Found::lecture)
        .toList();
    List<Lecture> shown = found.stream().limit(Math.clamp(limit, 1, SEARCH_LIMIT)).toList();
    return new LectureSearchResponse(found.size(), shown,
        reviewRepository.findSummaries(shown.stream().map(Lecture::courseNumber).distinct().toList()));
  }

  public TimetablesResponse getTimetables(UUID memberId) {
    List<Timetable> timetables = timetableRepository.findByMemberIdOrderByCreatedAt(memberId);
    // 지난 학기는 시간표가 있는 것만 최근 학기부터 붙인다
    List<Term> terms = Stream.concat(getTerms().stream(), timetables.stream().map(this::toTerm).sorted(Comparator.reverseOrder()))
        .distinct().toList();
    List<TimetableResponse> responses = terms.stream()
        .flatMap(term -> timetables.stream().filter(timetable -> timetable.isFor(term)).map(timetable -> toResponse(timetable, term, timetables)))
        .toList();
    return new TimetablesResponse(terms, responses, findAttending(responses, LocalDateTime.now(SEOUL)));
  }

  private Attending findAttending(List<TimetableResponse> timetables, LocalDateTime now) {
    LocalDate today = now.toLocalDate();
    Term term = Term.at(today);
    if (!classTimeService.isClassDay(today)) {
      return null;
    }
    return timetables.stream().filter(it -> it.main() && it.year() == term.year() && it.termCode().equals(term.code()))
        .flatMap(it -> it.lectures().stream())
        .flatMap(lecture -> classTimeService.findStarts(lecture, today).stream()
            .filter(start -> classTimeService.isAttendable(start, now))
            .map(start -> new Attending(lecture.name(), classTimeService.attendanceClosesAt(start).atZone(SEOUL).toOffsetDateTime())))
        .findFirst().orElse(null);
  }

  /** 날짜마다 대표 시간표의 수업 시간. 수업이 없는 날과 시간표가 없는 학기는 빈 목록이다 */
  public Map<LocalDate, List<Slot>> findClasses(UUID memberId, List<LocalDate> dates) {
    List<Timetable> mine = timetableRepository.findByMemberIdOrderByCreatedAt(memberId);
    return dates.stream().collect(Collectors.toMap(Function.identity(), date -> findClasses(mine, date)));
  }

  private List<Slot> findClasses(List<Timetable> mine, LocalDate date) {
    Term term = Term.at(date);
    List<String> keys = Timetable.findMain(mine.stream().filter(it -> it.isFor(term)).toList())
        .map(Timetable::getLectureKeys).orElse(List.of());
    if (keys.isEmpty() || !classTimeService.isClassDay(date)) {
      return List.of();
    }
    return lectureReader.getLectures(term).stream().filter(lecture -> keys.contains(lecture.key()))
        .flatMap(lecture -> classTimeService.findSlots(lecture, date).stream()).toList();
  }

  public TimetableResponse create(UUID memberId, TimetableRequest request) {
    Term term = getTerm(request.year(), request.termCode());
    if (timetableRepository.countByMemberIdAndImportedFalse(memberId) >= TIMETABLE_LIMIT) {
      throw new CustomException(ErrorCode.TIMETABLE_LIMIT);
    }
    checkLectures(term, request.lectureKeys(), List.of());
    return toResponse(timetableRepository.save(
        new Timetable(memberId, term, request.name().strip(), request.lectureKeys(), false)), term);
  }

  public TimetableResponse update(UUID memberId, UUID id, TimetableRequest request) {
    Timetable timetable = getTimetable(memberId, id);
    Term term = toTerm(timetable);
    checkLectures(term, request.lectureKeys(), timetable.getLectureKeys());
    timetable.update(request.name().strip(), request.lectureKeys());
    return toResponse(timetableRepository.save(timetable), term);
  }

  public void changeMain(UUID memberId, UUID id) {
    Timetable timetable = getTimetable(memberId, id);
    timetableRepository.changeMain(memberId, timetable.getYear(), timetable.getTermCode(), id);
  }

  public void delete(UUID memberId, UUID id) {
    timetableRepository.delete(getTimetable(memberId, id));
  }

  private Timetable getTimetable(UUID memberId, UUID id) {
    return timetableRepository.findByIdAndMemberId(id, memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // 이미 넣은 강의는 개설 강의에서 사라졌어도 그대로 둘 수 있다
  private void checkLectures(Term term, List<String> keys, List<String> saved) {
    Map<String, Lecture> offered = getLecturesByKey(term);
    if (keys.stream().anyMatch(key -> !offered.containsKey(key) && !saved.contains(key))) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    List<Lecture> lectures = keys.stream().map(offered::get).filter(Objects::nonNull).toList();
    for (int i = 0; i < lectures.size(); i++) {
      if (lectures.subList(i + 1, lectures.size()).stream().anyMatch(lectures.get(i)::conflictsWith)) {
        throw new CustomException(ErrorCode.LECTURE_OVERLAP);
      }
    }
  }

  private TimetableResponse toResponse(Timetable timetable, Term term) {
    return toResponse(timetable, term, timetableRepository.findByMemberIdOrderByCreatedAt(timetable.getMemberId()));
  }

  // mine은 이 학생의 모든 시간표를 만든 순서로 둔 것이다
  private TimetableResponse toResponse(Timetable timetable, Term term, List<Timetable> mine) {
    List<Lecture> lectures = List.of();
    if (!timetable.getLectureKeys().isEmpty()) {
      Map<String, Lecture> offered = getLecturesByKey(term);
      lectures = timetable.getLectureKeys().stream().map(offered::get).filter(Objects::nonNull).toList();
    }
    return new TimetableResponse(timetable.getId(), timetable.getYear(), timetable.getTermCode(), timetable.getName(), lectures,
        timetable.getLectureKeys().size() - lectures.size(),
        Timetable.findMain(mine.stream().filter(it -> it.isFor(term)).toList())
            .filter(it -> it.getId().equals(timetable.getId())).isPresent());
  }

  private Map<String, Lecture> getLecturesByKey(Term term) {
    return getLectures(term).stream().collect(Collectors.toMap(Lecture::key, Function.identity(), (first, same) -> first));
  }

  // 학교에 연결하지 못한 것을 강의가 없는 것으로 보이지 않게 한다
  List<Lecture> getLectures(Term term) {
    List<Lecture> lectures = lectureReader.getLectures(term);
    if (lectures.isEmpty()) {
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
    return lectures;
  }

  private List<Term> getTerms() {
    Term current = Term.at(LocalDate.now(SEOUL));
    return List.of(current.nextRegular(), current);
  }

  Term getTerm(int year, String code) {
    return getTerms().stream().filter(term -> term.year() == year && term.code().equals(code)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // 시간표는 정규 학기에만 만든다
  Term toTerm(Timetable timetable) {
    return new Term(timetable.getYear(), timetable.getTermCode(), "10".equals(timetable.getTermCode()) ? "1학기" : "2학기");
  }
}
