package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.OfferedSection;
import com.twinfang.sejongcampus.academic.core.Term;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.Lecture;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Component;

// 학교가 로그인 없이 공개하는 개설 강의를 읽는다
@Component
@RequiredArgsConstructor
public class OfferedCourseReader {

  private static final String UNDERGRADUATE = "20";

  private final SejongPublicData publicData;

  // 학수번호마다 분반을 모은다. 라이브러리는 학교에 연결하지 못해도 빈 목록을 주므로, 비어 있으면 다음에 다시 묻는다
  @Cacheable(cacheNames = "offered-courses", unless = "#result.isEmpty()")
  public Map<String, List<OfferedSection>> getSections(Term term) {
    return publicData.lectures(UNDERGRADUATE, String.valueOf(term.year()), term.code(), "", "", "").stream()
        .collect(Collectors.groupingBy(Lecture::getCourseNumber, Collectors.collectingAndThen(Collectors.toList(), this::toSections)));
  }

  // 여러 학과가 함께 여는 분반은 학과마다 한 줄씩 나온다
  private List<OfferedSection> toSections(List<Lecture> lectures) {
    return lectures.stream()
        .collect(Collectors.toMap(Lecture::getSection, this::toSection, (first, same) -> first))
        .values().stream().sorted(Comparator.comparing(OfferedSection::section)).toList();
  }

  private OfferedSection toSection(Lecture lecture) {
    return new OfferedSection(lecture.getSection(), blankToNull(lecture.getSchedule()), blankToNull(lecture.getInstructor()));
  }

  private static String blankToNull(String value) {
    return value == null || value.isBlank() ? null : value;
  }
}
