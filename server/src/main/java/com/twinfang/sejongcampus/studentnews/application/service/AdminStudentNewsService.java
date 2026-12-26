package com.twinfang.sejongcampus.studentnews.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedWriter;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsActionRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse.Action;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse.Report;
import com.twinfang.sejongcampus.studentnews.application.dto.response.MyStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.ReportedStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsAction;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsStatus;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsTab;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsReportRepository;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository.NewsRow;
import java.time.Instant;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminStudentNewsService {

  private static final String MY_NEWS_PATH = "/student-news/mine";

  private final StudentNewsRepository newsRepository;
  private final StudentNewsReportRepository reportRepository;
  private final StudentNewsViews views;
  private final StudentNewsPosters posters;
  private final StudentNewsCleaner cleaner;
  private final OfficialAccess officialAccess;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<AdminStudentNewsResponse> getNews(StudentNewsTab tab, int page, int size) {
    Page<NewsRow> rows = newsRepository.findTab(tab, PageRequest.of(page, size));
    List<MyStudentNewsResponse> details = views.toMine(rows.getContent(), null);
    List<AdminStudentNewsResponse> news = IntStream.range(0, details.size())
        .mapToObj(i -> toResponse(rows.getContent().get(i), details.get(i), List.of(), List.of())).toList();
    return new PageImpl<>(news, rows.getPageable(), rows.getTotalElements());
  }

  @Transactional(readOnly = true)
  public Map<StudentNewsTab, Long> getCounts() {
    Map<StudentNewsTab, Long> counts = new EnumMap<>(StudentNewsTab.class);
    for (StudentNewsTab tab : StudentNewsTab.values()) {
      counts.put(tab, newsRepository.count(tab));
    }
    return counts;
  }

  @Transactional(readOnly = true)
  public AdminStudentNewsResponse getOne(UUID id) {
    NewsRow row = newsRepository.findById(id, null).orElseThrow(this::notFound);
    return toResponse(row, views.toMine(List.of(row), null).getFirst(), reportRepository.findActions(id), reportRepository.findReports(id));
  }

  @Transactional(readOnly = true)
  public Page<ReportedStudentNewsResponse> getReported(boolean open, int page, int size) {
    return reportRepository.findReported(open, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public StoredFile getPoster(UUID id, UUID posterId) {
    return posters.get(newsRepository.findById(id, null).orElseThrow(this::notFound), posterId);
  }

  public FileResponse uploadPoster(MultipartFile file) {
    return fileService.upload(null, FilePurpose.STUDENT_NEWS_POSTER, file);
  }

  /** 신청을 거치지 않고 바로 올라간다. clubId와 groupId가 비어 있으면 세종캠퍼스 이름이다 */
  public UUID create(StudentNewsRequest request, String adminName) {
    requireOpen(request.groupId());
    StudentNewsContent content = request.toContent();
    UUID id = newsRepository.create(FeedWriter.of(null, request.groupId()), request.clubId(), StudentNewsStatus.APPROVED, content);
    posters.keep(id, null, content);
    adminActionRepository.insert(adminName, AdminActionType.STUDENT_NEWS_CREATE, "", content.title(), id);
    return id;
  }

  /** 확인받지 않고 바로 바뀐다. 확인할 고친 내용이 있으면 그 내용을 고친다 */
  public void update(UUID id, StudentNewsRequest request, String adminName) {
    NewsRow row = newsRepository.findForUpdate(id, null).filter(it -> it.deletedAt() == null).orElseThrow(this::notFound);
    if (!Objects.equals(row.groupId(), request.groupId())) {
      requireOpen(request.groupId());
    }
    StudentNewsContent content = request.toContent();
    if (row.edit() != null && row.edit().reason() == null) {
      newsRepository.saveEdit(id, FeedWriter.of(row.applicant() == null ? null : row.applicant().memberId(), row.groupId()), content);
      posters.keep(id, null, row.content(), content);
    } else {
      newsRepository.updateContent(id, content);
      // 돌려보낸 고친 내용은 올린 사람이 다시 고칠 수 있게 남긴다
      posters.keep(id, null, content, row.edit() == null ? content : row.edit().content());
    }
    newsRepository.changeHost(id, request.clubId(), request.groupId());
    record(adminName, AdminActionType.STUDENT_NEWS_UPDATE, row, content.title());
  }

  /** 신청을 승인하거나 돌려보내는 것만 한다. 나머지는 웹에서 한다 */
  public void handleApplication(UUID id, StudentNewsActionRequest request, String adminName) {
    if (request.action() != StudentNewsAction.APPROVE && request.action() != StudentNewsAction.REJECT) {
      throw new CustomException(ErrorCode.APP_ADMIN_WEB_ONLY);
    }
    handle(id, request, adminName);
  }

  public void handle(UUID id, StudentNewsActionRequest request, String adminName) {
    NewsRow row = newsRepository.findForUpdate(id, null).orElseThrow(this::notFound);
    if (row.version() != request.version() || !isAllowed(row, request.action())) {
      throw new CustomException(ErrorCode.STUDENT_NEWS_CHANGED);
    }
    switch (request.action()) {
      case APPROVE -> approve(row);
      case REJECT -> reject(row, request.reason());
      case TAKE_DOWN -> takeDown(row, request.reason(), adminName);
      case RESTORE -> restore(row);
      case DELETE -> {
        newsRepository.delete(id, request.reason());
        reportRepository.handle(id, adminName);
        // 지운 소식은 볼 화면이 없어 목록으로 보낸다
        notifyApplicant(row, row.content().title() + " 소식을 지웠어요", request.reason(), MY_NEWS_PATH);
      }
      case PURGE -> cleaner.purge(id);
      case REPORT_DISMISS -> reportRepository.handle(id, adminName);
    }
    String title = shown(row).title();
    record(adminName, AdminActionType.valueOf("STUDENT_NEWS_" + request.action()), row,
        request.reason() == null ? title : title + " · " + request.reason());
  }

  private void requireOpen(UUID groupId) {
    if (groupId != null) {
      officialAccess.requireOpen(groupId);
    }
  }

  private boolean isAllowed(NewsRow row, StudentNewsAction action) {
    boolean deleted = row.deletedAt() != null;
    return switch (action) {
      case APPROVE, REJECT -> row.waiting();
      case TAKE_DOWN -> row.approved();
      case RESTORE -> deleted || row.status() == StudentNewsStatus.HIDDEN;
      case DELETE -> !deleted;
      case PURGE -> deleted;
      case REPORT_DISMISS -> row.openReports() > 0;
    };
  }

  // 멈추거나 지운 단체의 신청은 승인해도 보이지 않으므로 다시 연 뒤에 승인한다
  private void approve(NewsRow row) {
    requireOpen(row.groupId());
    if (!shown(row).endsAt().isAfter(Instant.now())) {
      throw new CustomException(ErrorCode.STUDENT_NEWS_APPLICATION_ENDED);
    }
    if (row.status() == StudentNewsStatus.PENDING) {
      newsRepository.changeStatus(row.id(), StudentNewsStatus.APPROVED, null);
      notifyApplicant(row, shown(row).title() + " 소식이 올라갔어요", "이제 다른 학생이 볼 수 있어요.");
      return;
    }
    newsRepository.updateContent(row.id(), row.edit().content());
    newsRepository.approveEdit(row.id());
    posters.keep(row.id(), null, row.edit().content());
    notifyApplicant(row, shown(row).title() + " 소식을 바꿨어요", "고친 내용을 이제 다른 학생이 볼 수 있어요.");
  }

  // 고친 내용을 돌려보내면 전에 확인받은 소식은 그대로 보인다
  private void reject(NewsRow row, String reason) {
    if (row.status() == StudentNewsStatus.PENDING) {
      newsRepository.changeStatus(row.id(), StudentNewsStatus.REJECTED, reason);
    } else {
      newsRepository.rejectEdit(row.id(), reason);
    }
    notifyApplicant(row, shown(row).title() + " 소식을 돌려보냈어요", reason);
  }

  private void takeDown(NewsRow row, String reason, String adminName) {
    newsRepository.changeStatus(row.id(), StudentNewsStatus.HIDDEN, reason);
    newsRepository.deleteEdit(row.id());
    posters.keep(row.id(), null, row.content());
    reportRepository.handle(row.id(), adminName);
    // 확인하던 고친 내용은 버리므로 올라가 있던 제목으로 알린다
    notifyApplicant(row, row.content().title() + " 소식을 내렸어요", reason);
  }

  // 지운 것은 지우기 전 상태로, 내린 것은 올라간 상태로 되돌린다
  private void restore(NewsRow row) {
    if (row.deletedAt() != null) {
      newsRepository.undelete(row.id());
    } else {
      newsRepository.changeStatus(row.id(), StudentNewsStatus.APPROVED, null);
    }
  }

  // 관리자가 만들었거나 신청한 회원이 탈퇴했으면 받을 사람이 없다. 고쳐서 다시 신청할 수 있어 버전마다 알린다
  private void notifyApplicant(NewsRow row, String title, String body) {
    notifyApplicant(row, title, body, MY_NEWS_PATH + "/" + row.id());
  }

  private void notifyApplicant(NewsRow row, String title, String body, String path) {
    if (row.applicant() != null) {
      eventPublisher.publishEvent(new NotificationRequested(row.applicant().memberId(), NotificationKind.STUDENT_NEWS_APPLICATION,
          "STUDENT_NEWS:" + row.id() + ":" + row.version(), title, body, path));
    }
  }

  /** 확인할 고친 내용이 있으면 그것을 관리자가 본다 */
  private StudentNewsContent shown(NewsRow row) {
    return row.edit() != null && row.edit().reason() == null ? row.edit().content() : row.content();
  }

  private void record(String adminName, AdminActionType type, NewsRow row, String detail) {
    adminActionRepository.insert(adminName, type, row.applicant() == null ? "" : row.applicant().studentId(), detail, row.id());
  }

  private AdminStudentNewsResponse toResponse(NewsRow row, MyStudentNewsResponse detail, List<Action> actions, List<Report> reports) {
    return new AdminStudentNewsResponse(detail, row.applicant(), row.hostOpen(), row.version(), row.appliedAt(), row.deletedAt(), row.deleteReason(),
        row.deletedAt() == null ? null : row.deletedAt().plus(StudentNewsCleaner.KEEP), row.openReports(), actions, reports);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
