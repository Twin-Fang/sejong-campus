package com.twinfang.sejongcampus.timetable.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.timetable.application.dto.response.CurriculumResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.CurriculumUploadResponse;
import com.twinfang.sejongcampus.timetable.core.Curriculum;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.CurriculumRepository;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.CurriculumRepository.Upload;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.ObjectMapper;

// 수강편람은 한 학기 동안 그대로라, AI로 정리한 파일을 관리자가 학기마다 한 번 올린다
@Service
@RequiredArgsConstructor
public class CurriculumService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int PROBLEM_LIMIT = 20;

  private final CurriculumRepository curriculumRepository;
  private final LectureReader lectureReader;
  private final ObjectMapper objectMapper;
  private final AdminActionRepository adminActionRepository;

  public Curriculum getCurriculum() {
    return objectMapper.readValue(getContent(), Curriculum.class);
  }

  // 다음 편람은 지금 파일을 AI에 견본으로 주고 만든다
  public String getContent() {
    return curriculumRepository.findLatest().map(Upload::content).orElseGet(this::readDefault);
  }

  public CurriculumResponse getStatus() {
    Curriculum curriculum = getCurriculum();
    Optional<Upload> upload = curriculumRepository.findLatest();
    return new CurriculumResponse(curriculum.source(),
        curriculum.courses().stream().map(Curriculum.Course::year).distinct().sorted().toList(), curriculum.courses().size(),
        curriculum.checks().size(), upload.map(Upload::uploadedBy).orElse(null), upload.map(Upload::createdAt).orElse(null),
        findUnmatched(curriculum));
  }

  @Transactional
  public CurriculumUploadResponse upload(String content, String uploadedBy) {
    Curriculum curriculum;
    try {
      curriculum = objectMapper.readValue(content, Curriculum.class);
    } catch (JacksonException e) {
      return new CurriculumUploadResponse(false, List.of("파일을 읽지 못했어요. 지금 쓰는 파일과 모양이 같은 JSON인지 확인해 주세요."));
    }
    List<String> problems = curriculum.findProblems();
    if (!problems.isEmpty()) {
      return new CurriculumUploadResponse(false, problems.stream().limit(PROBLEM_LIMIT).toList());
    }
    curriculumRepository.save(content, uploadedBy);
    adminActionRepository.insert(uploadedBy, AdminActionType.CURRICULUM_UPLOAD, curriculum.source());
    return new CurriculumUploadResponse(true, List.of());
  }

  // 학교에 연결하지 못하면 견줄 강의가 없어 비워 둔다
  private List<String> findUnmatched(Curriculum curriculum) {
    Term current = Term.at(LocalDate.now(SEOUL));
    Set<String> offered = Stream.of(current, current.nextRegular()).flatMap(term -> lectureReader.getLectures(term).stream())
        .map(Lecture::name).collect(Collectors.toSet());
    return offered.isEmpty() ? List.of() : curriculum.courses().stream().map(course -> curriculum.currentName(course.course()))
        .distinct().filter(name -> !offered.contains(name)).toList();
  }

  private String readDefault() {
    try {
      return new ClassPathResource("curriculum.json").getContentAsString(StandardCharsets.UTF_8);
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }
}
