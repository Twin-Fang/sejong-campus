package com.twinfang.sejongcampus.studentnews.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubAccess;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedWriter;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.studentnews.application.dto.request.StudentNewsRequest;
import com.twinfang.sejongcampus.studentnews.application.dto.response.MyStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.StudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsReportReason;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsStatus;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsReportRepository;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository.NewsRow;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 보고 올리는 소식. 볼 수 없는 소식은 없는 것과 똑같이 답한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class StudentNewsService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int MAX_PER_DAY = 5;

  private final StudentNewsRepository newsRepository;
  private final StudentNewsReportRepository reportRepository;
  private final StudentNewsViews views;
  private final StudentNewsPosters posters;
  private final ClubAccess clubAccess;
  private final OfficialAccess officialAccess;

  @Transactional(readOnly = true)
  public List<StudentNewsResponse> getLive(UUID memberId) {
    return views.toResponses(newsRepository.findLive(memberId));
  }

  @Transactional(readOnly = true)
  public List<StudentNewsResponse> getSaved(UUID memberId) {
    return views.toResponses(newsRepository.findSaved(memberId));
  }

  @Transactional(readOnly = true)
  public StudentNewsResponse get(UUID id, UUID memberId) {
    return views.toResponses(List.of(findVisible(id, memberId))).getFirst();
  }

  @Transactional(readOnly = true)
  public StoredFile getPoster(UUID id, UUID posterId, UUID memberId) {
    NewsRow row = findVisible(id, memberId);
    // 확인하고 있는 포스터는 올린 사람만 본다
    if (!row.mine() && !row.content().posterIds().contains(posterId)) {
      throw notFound();
    }
    return posters.get(row, posterId);
  }

  @Transactional(readOnly = true)
  public List<MyStudentNewsResponse> getMine(UUID memberId) {
    return views.toMine(newsRepository.findMine(memberId), memberId);
  }

  @Transactional(readOnly = true)
  public MyStudentNewsResponse getMine(UUID id, UUID memberId) {
    return views.toMine(List.of(requireMine(newsRepository.findById(id, memberId)
        .orElseThrow(this::notFound), memberId)), memberId).getFirst();
  }

  public UUID create(UUID memberId, StudentNewsRequest request) {
    if (request.clubId() != null) {
      requireClub(request.clubId(), memberId);
    }
    // 동아리는 clubId로만 받는다
    if (request.groupId() != null && officialAccess.requireWritable(request.groupId(), memberId).kind() == OfficialKind.CLUB) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    StudentNewsContent content = requireUpcoming(request);
    if (newsRepository.countCreatedSince(memberId, LocalDate.now(SEOUL).atStartOfDay(SEOUL).toInstant()) >= MAX_PER_DAY) {
      throw new CustomException(ErrorCode.TOO_MANY_STUDENT_NEWS);
    }
    UUID id = newsRepository.create(FeedWriter.of(memberId, request.groupId()), request.clubId(), StudentNewsStatus.PENDING, content);
    posters.keep(id, memberId, content);
    return id;
  }

  /** 올라간 소식이면 승인할 때까지 전에 확인받은 내용을 그대로 보여 준다 */
  public void update(UUID id, UUID memberId, StudentNewsRequest request) {
    NewsRow row = findMineForUpdate(id, memberId);
    StudentNewsContent content = requireUpcoming(request);
    if (row.approved()) {
      if (!row.live()) {
        throw new CustomException(ErrorCode.STUDENT_NEWS_ENDED);
      }
      newsRepository.saveEdit(id, FeedWriter.of(memberId, row.groupId()), content);
      posters.keep(id, memberId, row.content(), content);
      return;
    }
    newsRepository.updateContent(id, content);
    newsRepository.apply(id, FeedWriter.of(memberId, row.groupId()));
    posters.keep(id, memberId, content);
  }

  /** 까닭을 비워 관리자가 내린 것과 나눈다 */
  public void takeDown(UUID id, UUID memberId) {
    NewsRow row = findMineForUpdate(id, memberId);
    if (!row.approved()) {
      throw new CustomException(ErrorCode.STUDENT_NEWS_CHANGED);
    }
    newsRepository.changeStatus(id, StudentNewsStatus.HIDDEN, null);
    newsRepository.deleteEdit(id);
    posters.keep(id, memberId, row.content());
  }

  /** 신청을 거두는 일도 같다. 90일 뒤에 완전히 지운다 */
  public void delete(UUID id, UUID memberId) {
    findMineForUpdate(id, memberId);
    newsRepository.delete(id, null);
  }

  public void save(UUID id, UUID memberId) {
    findVisible(id, memberId);
    newsRepository.save(id, memberId);
  }

  public void unsave(UUID id, UUID memberId) {
    newsRepository.unsave(id, memberId);
  }

  public void report(UUID id, UUID memberId, StudentNewsReportReason reason) {
    if (findVisible(id, memberId).mine()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    reportRepository.create(id, memberId, reason);
  }

  /** 올라간 것은 누구나, 끝난 것은 저장한 사람도, 나머지는 올린 사람만 본다. 멈추거나 차단한 동아리나 단체의 것은 볼 수 없다 */
  private NewsRow findVisible(UUID id, UUID memberId) {
    return newsRepository.findById(id, memberId)
        .filter(NewsRow::shown)
        .filter(row -> row.live() || (row.approved() && row.saved()) || (row.deletedAt() == null && row.mine()))
        .orElseThrow(this::notFound);
  }

  private NewsRow findMineForUpdate(UUID id, UUID memberId) {
    return requireMine(newsRepository.findForUpdate(id, memberId).orElseThrow(this::notFound), memberId);
  }

  // 동아리의 권한은 ClubAccess가, 단체의 권한은 OfficialAccess가 정한다
  private NewsRow requireMine(NewsRow row, UUID memberId) {
    if (row.deletedAt() != null || (row.clubId() == null && row.groupId() == null && !row.mine())) {
      throw notFound();
    }
    if (row.clubId() != null) {
      requireClub(row.clubId(), memberId);
    }
    if (row.groupId() != null) {
      officialAccess.requireWritable(row.groupId(), memberId);
    }
    return row;
  }

  private void requireClub(UUID clubId, UUID memberId) {
    clubAccess.requireManager(clubId, memberId);
    officialAccess.requireOpen(clubId);
  }

  private StudentNewsContent requireUpcoming(StudentNewsRequest request) {
    if (!request.endsAt().isAfter(Instant.now())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "끝나는 때를 지금보다 뒤로 골라 주세요.");
    }
    return request.toContent();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
