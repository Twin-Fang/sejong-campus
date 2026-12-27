package com.twinfang.sejongcampus.ecampus.application.service;

import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.core.AcademicData.CurrentCourse;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.entity.AcademicRecord;
import com.twinfang.sejongcampus.academic.infrastructure.repository.AcademicRecordRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.ecampus.application.dto.request.CourseInfoRequest;
import com.twinfang.sejongcampus.ecampus.application.dto.request.CourseNotificationRequest;
import com.twinfang.sejongcampus.ecampus.application.dto.response.CourseInfoResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.CourseNotificationResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusConnectionResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusCourseDetailResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusCourseResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusCourseResponse.Slot;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusCoursesResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusPostDetailResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusPostResponse;
import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusTaskResponse;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Article;
import com.twinfang.sejongcampus.ecampus.core.PostKind;
import com.twinfang.sejongcampus.ecampus.infrastructure.client.EcampusClient;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusCollectRepository;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusRepository;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusRepository.Connection;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusRepository.CourseRow;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusRepository.PostRow;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusRepository.TaskRow;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

// 학교에 물어보는 동안 DB 연결을 잡지 않도록 트랜잭션으로 묶지 않는다
@Service
@RequiredArgsConstructor
public class EcampusService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final Duration REFRESH_INTERVAL = Duration.ofMinutes(10);
  private static final int PREVIEW_SIZE = 5;
  private static final String ARTICLE_MODULE = "ubboard";

  private final EcampusRepository repository;
  private final EcampusCollectRepository collectRepository;
  private final EcampusCollector ecampusCollector;
  private final EcampusClient ecampusClient;
  private final AcademicRecordRepository academicRecordRepository;
  private final LectureReader lectureReader;

  public EcampusConnectionResponse getConnection(UUID memberId) {
    return repository.findConnection(memberId)
        .map(it -> new EcampusConnectionResponse(true, it.passwordRequired(), ecampusCollector.isCollecting(memberId), it.connectedAt(), it.checkedAt()))
        .orElse(EcampusConnectionResponse.NONE);
  }

  // 접속되는지 먼저 본다. 저장한 비밀번호가 없거나 접속하지 못하면 연결하지 않은 것으로 둔다. 모으기는 뒤에서 한다
  public EcampusConnectionResponse connect(UUID memberId) {
    ecampusClient.getCourses(memberId);
    repository.connect(memberId);
    startCollecting(memberId);
    return getConnection(memberId);
  }

  public void disconnect(UUID memberId) {
    ecampusClient.disconnect(memberId);
    repository.disconnect(memberId);
    collectRepository.deleteUnusedCourses();
  }

  public EcampusConnectionResponse refresh(UUID memberId) {
    if (requireConnection(memberId).passwordRequired()) {
      throw new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED);
    }
    if (!repository.startRefresh(memberId, Instant.now().minus(REFRESH_INTERVAL))) {
      throw new CustomException(ErrorCode.ECAMPUS_REFRESH_LIMIT);
    }
    startCollecting(memberId);
    return getConnection(memberId);
  }

  private void startCollecting(UUID memberId) {
    if (ecampusCollector.begin(memberId)) {
      ecampusCollector.collectMember(memberId);
    }
  }

  public EcampusCoursesResponse getCourses(UUID memberId) {
    Connection connection = requireConnection(memberId);
    AcademicData academic = findAcademic(memberId);
    return new EcampusCoursesResponse(Term.at(LocalDate.now(SEOUL)), connection.checkedAt(), connection.hiddenInfo(),
        repository.findCourses(memberId).stream().map(course -> toCourse(course, academic)).toList());
  }

  public List<EcampusTaskResponse> getDeadlines(UUID memberId) {
    requireConnection(memberId);
    return repository.findOpenTasks(memberId).stream().map(this::toTask).toList();
  }

  /** from부터 until 전까지 마감하는 과제와 영상. 연결하지 않았으면 비어 있다 */
  public List<EcampusTaskResponse> getTasksDue(UUID memberId, Instant from, Instant until) {
    return repository.findTasksDue(memberId, from, until).stream().map(this::toTask).toList();
  }

  public EcampusCourseDetailResponse getCourse(UUID memberId, long courseId) {
    Connection connection = requireConnection(memberId);
    CourseRow course = requireCourse(memberId, courseId);
    return new EcampusCourseDetailResponse(toCourse(course, findAcademic(memberId)), connection.hiddenInfo(),
        repository.findTasks(memberId, courseId).stream().map(this::toTask).toList(),
        findPosts(memberId, courseId, PostKind.NOTICE, PageRequest.of(0, PREVIEW_SIZE)), repository.countPosts(memberId, courseId, PostKind.NOTICE),
        findPosts(memberId, courseId, PostKind.MATERIAL, PageRequest.of(0, PREVIEW_SIZE)), repository.countPosts(memberId, courseId, PostKind.MATERIAL));
  }

  public Page<EcampusPostResponse> getPosts(UUID memberId, long courseId, PostKind kind, int page, int size) {
    requireCourse(memberId, courseId);
    PageRequest pageable = PageRequest.of(page, size);
    return new PageImpl<>(findPosts(memberId, courseId, kind, pageable), pageable, repository.countPosts(memberId, courseId, kind));
  }

  /** 내용은 저장하지 않고, 열 때마다 그 학생의 접속으로 받는다 */
  public EcampusPostDetailResponse getPost(UUID memberId, UUID postId) {
    PostRow post = requirePost(memberId, postId);
    if (!ARTICLE_MODULE.equals(post.module())) {
      return new EcampusPostDetailResponse(toPost(post), post.courseName(), null, "", List.of(), false);
    }
    Article article = ecampusClient.getArticle(memberId, post.boardId(), post.sourceId());
    return new EcampusPostDetailResponse(toPost(post), post.courseName(), article.postedAt(), article.content(), article.attachments(), article.hasImages());
  }

  public void readPost(UUID memberId, UUID postId) {
    repository.readPost(memberId, requirePost(memberId, postId).id());
  }

  public void readPosts(UUID memberId, long courseId, PostKind kind) {
    repository.readPosts(memberId, courseId, kind);
  }

  public CourseInfoResponse updateCourseInfo(UUID memberId, CourseInfoRequest request) {
    return new CourseInfoResponse(repository.updateHiddenInfo(memberId, request.info())
        .orElseThrow(() -> new CustomException(ErrorCode.ECAMPUS_NOT_CONNECTED)));
  }

  public CourseNotificationResponse updateNotifications(UUID memberId, long courseId, CourseNotificationRequest request) {
    requireConnection(memberId);
    return new CourseNotificationResponse(repository.updateMutedKinds(memberId, courseId, request.kinds())
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)));
  }

  private Connection requireConnection(UUID memberId) {
    return repository.findConnection(memberId).orElseThrow(() -> new CustomException(ErrorCode.ECAMPUS_NOT_CONNECTED));
  }

  private CourseRow requireCourse(UUID memberId, long courseId) {
    requireConnection(memberId);
    return repository.findCourses(memberId).stream().filter(course -> course.id() == courseId).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private PostRow requirePost(UUID memberId, UUID postId) {
    requireConnection(memberId);
    return repository.findPost(memberId, postId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private AcademicData findAcademic(UUID memberId) {
    return academicRecordRepository.findById(memberId).map(AcademicRecord::getData).orElse(null);
  }

  private List<EcampusPostResponse> findPosts(UUID memberId, long courseId, PostKind kind, PageRequest page) {
    return repository.findPosts(memberId, courseId, kind, page.getPageSize(), page.getOffset()).stream().map(this::toPost).toList();
  }

  private EcampusPostResponse toPost(PostRow post) {
    boolean article = ARTICLE_MODULE.equals(post.module());
    return new EcampusPostResponse(post.id(), post.courseId(), post.kind(), post.title(), post.postedOn(), post.unread(), article,
        article ? ecampusClient.articleUrl(post.boardId(), post.sourceId()) : ecampusClient.moduleUrl(post.module(), post.sourceId()));
  }

  private EcampusTaskResponse toTask(TaskRow task) {
    String url = switch (task.kind()) {
      case ASSIGNMENT -> ecampusClient.moduleUrl("assign", task.moduleId());
      case VIDEO -> ecampusClient.courseUrl(task.courseId(), task.moduleId());
    };
    return new EcampusTaskResponse(task.id(), task.courseId(), task.courseName(), task.kind(), task.title(), task.startsAt(), task.endsAt(), task.done(), url);
  }

  private EcampusCourseResponse toCourse(CourseRow course, AcademicData academic) {
    String section = findSection(course, academic);
    List<Lecture> lectures = section == null ? List.of() : lectureReader.getLectures(toTerm(course)).stream()
        .filter(it -> it.courseNumber().equals(course.courseNumber()) && it.section().equals(section)).toList();
    Lecture lecture = lectures.isEmpty() ? null : lectures.getFirst();
    return new EcampusCourseResponse(course.id(), course.name(), course.courseNumber(), section, course.extracurricular(),
        lecture == null ? List.of() : mergeSlots(lecture.slots()), lecture == null || lecture.room().isEmpty() ? null : lecture.room(),
        findInstructor(lectures), course.newNoticeCount(), course.newMaterialCount(), course.todoCount(), course.mutedKinds(),
        ecampusClient.courseUrl(course.id(), null));
  }

  // 학수번호와 분반이 같아도 학과마다 교수님이 다를 수 있다. 어느 쪽인지 모르면 비워 둔다
  private static String findInstructor(List<Lecture> lectures) {
    List<String> instructors = lectures.stream().map(Lecture::instructor).distinct().toList();
    return instructors.size() != 1 || instructors.getFirst().isEmpty() ? null : instructors.getFirst();
  }

  // 공동 분반은 학사정보시스템의 수강 내역으로 실제 듣는 분반을 고른다
  private String findSection(CourseRow course, AcademicData academic) {
    List<String> sections = course.sections().isEmpty() ? List.of() : Arrays.asList(course.sections().split(","));
    if (sections.size() <= 1) {
      return sections.isEmpty() ? null : sections.getFirst();
    }
    if (academic == null || academic.currentTerm() == null || academic.currentTerm().compareTo(toTerm(course)) != 0) {
      return null;
    }
    return academic.currentCourses().stream().filter(it -> it.courseNumber().equals(course.courseNumber()))
        .map(CurrentCourse::section).filter(sections::contains).findFirst().orElse(null);
  }

  private static Term toTerm(CourseRow course) {
    return new Term(course.year(), course.termCode(), "10".equals(course.termCode()) ? "1학기" : "2학기");
  }

  private static List<Slot> mergeSlots(List<Lecture.Slot> slots) {
    List<Slot> merged = new ArrayList<>();
    for (Lecture.Slot slot : slots) {
      Slot last = merged.isEmpty() ? null : merged.getLast();
      if (last != null && last.day().equals(slot.day()) && last.end().equals(slot.start())) {
        merged.set(merged.size() - 1, new Slot(last.day(), last.start(), slot.end()));
      } else {
        merged.add(new Slot(slot.day(), slot.start(), slot.end()));
      }
    }
    return merged;
  }
}
