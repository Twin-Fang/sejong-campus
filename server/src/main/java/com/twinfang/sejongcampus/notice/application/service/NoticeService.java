package com.twinfang.sejongcampus.notice.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.analysis.infrastructure.repository.NoticeAnalysisRepository;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeCorrectionRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeReclassifyRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.SourceCheckRequest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeCategoryCountResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeDetailResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticePost;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.OpenNoticeResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.SourceCheckTargetResponse;
import com.twinfang.sejongcampus.notice.application.dto.response.StoredNoticeResponse;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.notice.core.PostKey;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeCategoryRepository;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.notice.infrastructure.repository.OpenNoticeSpecification;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Collection;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class NoticeService {

  private static final Sort LATEST = Sort.by(Sort.Direction.DESC, "publishedAt", "createdAt", "id");
  private static final Sort CLOSING_SOON = Sort.by(Sort.Order.asc("applyEnd").nullsLast(), Sort.Order.desc("publishedAt"), Sort.Order.asc("id"));
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int UNDATED_VISIBLE_DAYS = 30;
  private static final int SIMILAR_COUNT = 3;
  // 실제 공지끼리 재 보니 이보다 멀면 주제가 다른 공지가 섞였다(#769)
  private static final double SIMILAR_MAX_DISTANCE = 0.32;

  private final NoticeRepository noticeRepository;
  private final NoticeCategoryRepository noticeCategoryRepository;
  private final NoticeAnalysisRepository noticeAnalysisRepository;
  private final PastNoticeService pastNoticeService;
  private final NoticeChunkRepository noticeChunkRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional
  public void upsertAll(List<NoticeUpsertRequest> requests) {
    requests.forEach(this::upsert);
  }

  public List<String> getArticleNos(String source) {
    return noticeRepository.findArticleNosBySource(source);
  }

  public List<StoredNoticeResponse> getStoredNotices(UUID after) {
    return noticeRepository.findTop500ByIdGreaterThanOrderById(after).stream().map(StoredNoticeResponse::from).toList();
  }

  @Transactional
  public void reclassifyAll(List<NoticeReclassifyRequest> requests) {
    Map<UUID, Notice> notices = noticeRepository.findAllById(requests.stream().map(NoticeReclassifyRequest::id).toList()).stream()
        .collect(Collectors.toMap(Notice::getId, Function.identity()));
    Map<UUID, AnalysisResult> analyses = findAnalyses(notices.keySet());
    requests.stream().filter(request -> notices.containsKey(request.id())).forEach(request -> {
      Notice notice = notices.get(request.id());
      notice.reclassify(request);
      notice.resolve(analyses.get(notice.getId()));
    });
  }

  public List<SourceCheckTargetResponse> getSourceCheckTargets() {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    return noticeRepository.findAll(OpenNoticeSpecification.isOpen(now, undatedSince(now), ExternalSources.NAMES)).stream()
        .map(SourceCheckTargetResponse::from)
        .toList();
  }

  @Transactional
  public void saveSourceChecks(List<SourceCheckRequest> requests) {
    Map<Boolean, List<UUID>> ids = requests.stream().collect(Collectors.partitioningBy(
        SourceCheckRequest::gone, Collectors.mapping(SourceCheckRequest::id, Collectors.toList())));
    noticeRepository.markSourceGone(ids.get(true), Instant.now());
    noticeRepository.clearSourceGone(ids.get(false));
  }

  @Transactional
  @CacheEvict(cacheNames = {"campus-events", "campus-buildings", "campus-building-notices", "open-notices",
      "open-notice-pages", "open-notice-categories", "closing-today-notices"}, allEntries = true)
  public void correct(UUID id, NoticeCorrectionRequest request, String adminName) {
    Notice notice = findNotice(id);
    notice.correct(request, findAnalysis(id), adminName);
    adminActionRepository.insert(adminName, AdminActionType.NOTICE_CORRECT, notice.getTitle());
  }

  public Page<NoticeSummaryResponse> getNotices(Interest category, int page, int size) {
    Pageable pageable = PageRequest.of(page, size, LATEST);
    Page<Notice> notices = category == null
        ? noticeRepository.findAll(pageable)
        : noticeRepository.findByCategory(category, pageable);
    return notices.map(NoticeSummaryResponse::from);
  }

  public List<NoticeStatsResponse> getStats() {
    return noticeRepository.findStats();
  }

  // department는 보는 학생의 학과다. 다른 학과와 단과대학 게시판 글을 빼고, null이면 학과 게시판 글을 모두 뺀다
  // departmentOnly면 그 학과와 단과대학 게시판의 글만 준다
  @Cacheable(cacheNames = "open-notice-pages", sync = true)
  public Page<NoticeSummaryResponse> getOpenNotices(Interest category, String department, boolean departmentOnly, int page, int size) {
    Set<String> sources = DepartmentBoards.sourcesOf(department);
    Specification<Notice> open = departmentOnly
        ? openNotices(department).and((notice, query, builder) -> notice.get("source").in(sources))
        : openNotices(department);
    Specification<Notice> condition = category == null ? open
        : open.and((notice, query, builder) -> builder.equal(notice.get("category"), category));
    return noticeRepository.findAll(condition, PageRequest.of(page, size, CLOSING_SOON)).map(NoticeSummaryResponse::from);
  }

  @Cacheable(cacheNames = "open-notices", sync = true)
  public List<NoticeSummaryResponse> getAllOpenNotices(String department) {
    return noticeRepository.findAll(openNotices(department), CLOSING_SOON).stream().map(NoticeSummaryResponse::from).toList();
  }

  @Cacheable(cacheNames = "open-notice-categories", sync = true)
  public List<NoticeCategoryCountResponse> getOpenNoticeCategories(String department) {
    return noticeCategoryRepository.count(openNotices(department));
  }

  @Cacheable(cacheNames = "closing-today-notices", sync = true)
  public List<OpenNoticeResponse> getClosingTodayNotices() {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    return groupCopies(noticeRepository.findClosingOn(now.toLocalDate(), ApplyPeriod.minuteOf(now), ExternalSources.NAMES))
        .map(this::mergeCopies)
        .toList();
  }

  // 다른 학과나 단과대학 게시판의 글인지. 학과를 모르면 학과 게시판 글은 모두 그렇다고 본다
  public boolean isOtherDepartment(String source, String department) {
    return DepartmentBoards.isHiddenFrom(source, department);
  }

  public NoticeDetailResponse getNotice(UUID id) {
    Notice notice = findNotice(id);
    return NoticeDetailResponse.of(notice, findAnalysis(id), pastNoticeService.getPastPosts(notice));
  }

  // 신청 가능 목록에 보이는 공지에서만 고른다. 다른 게시판에 올라온 같은 글과 지난번 같은 공지는 뺀다.
  // 목록 조건은 같은 글을 거르느라 느려서 가까운 공지에만 건다
  public List<NoticeSummaryResponse> getSimilarNotices(UUID id) {
    Notice notice = findNotice(id);
    LocalDate today = LocalDate.now(SEOUL);
    List<UUID> nearIds = noticeChunkRepository.findNearNoticeIds(id, today, today.minusDays(UNDATED_VISIBLE_DAYS), SIMILAR_MAX_DISTANCE);
    if (nearIds.isEmpty()) {
      return List.of();
    }
    PostKey postKey = PostKey.from(notice);
    Set<UUID> pastIds = pastNoticeService.getPastPosts(notice).stream().map(NoticePost::id).collect(Collectors.toSet());
    Specification<Notice> isNear = (candidate, query, builder) -> candidate.get("id").in(nearIds);
    return noticeRepository.findAll(openNotices(null).and(isNear)).stream()
        .filter(candidate -> !pastIds.contains(candidate.getId()) && !PostKey.from(candidate).equals(postKey))
        .sorted(Comparator.comparingInt(candidate -> nearIds.indexOf(candidate.getId())))
        .limit(SIMILAR_COUNT)
        .map(NoticeSummaryResponse::from)
        .toList();
  }

  private Notice findNotice(UUID id) {
    return noticeRepository.findById(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private AnalysisResult findAnalysis(UUID noticeId) {
    return noticeAnalysisRepository.findByNoticeId(noticeId).map(NoticeAnalysis::getResult).orElse(null);
  }

  private Map<UUID, AnalysisResult> findAnalyses(Collection<UUID> noticeIds) {
    return noticeAnalysisRepository.findByNoticeIdIn(noticeIds).stream()
        .collect(Collectors.toMap(NoticeAnalysis::getNoticeId, NoticeAnalysis::getResult));
  }

  // 목록, 분야별 건수, 추천이 모두 이 조건을 써서 수가 서로 맞는다. 외부 공모전은 학교 공지가 묻히지 않게 뺀다
  private Specification<Notice> openNotices(String department) {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    Set<String> excludedSources = Stream.concat(ExternalSources.NAMES.stream(), DepartmentBoards.sourcesHiddenFrom(department).stream())
        .collect(Collectors.toSet());
    return OpenNoticeSpecification.of(now, undatedSince(now), excludedSources);
  }

  // 여러 게시판에 올라온 같은 공지끼리 묶는다. 묶음과 묶음 안의 순서는 받은 순서다
  private Stream<List<Notice>> groupCopies(List<Notice> notices) {
    return notices.stream().collect(Collectors.groupingBy(PostKey::from, LinkedHashMap::new, Collectors.toList())).values().stream();
  }

  private LocalDate undatedSince(LocalDateTime now) {
    return now.toLocalDate().minusDays(UNDATED_VISIBLE_DAYS);
  }

  // 학과 게시판에만 올라온 공지는 그 학과들을 모두 준다. 하나라도 다른 게시판에 있으면 모두가 보는 그 글을 고른다
  private OpenNoticeResponse mergeCopies(List<Notice> copies) {
    return copies.stream()
        .filter(notice -> DepartmentBoards.departmentsOf(notice.getSource()) == null)
        .findFirst()
        .map(notice -> new OpenNoticeResponse(NoticeSummaryResponse.from(notice), null))
        .orElseGet(() -> new OpenNoticeResponse(NoticeSummaryResponse.from(copies.getFirst()),
            copies.stream().flatMap(notice -> DepartmentBoards.departmentsOf(notice.getSource()).stream()).distinct().toList()));
  }

  private void upsert(NoticeUpsertRequest request) {
    Notice notice = noticeRepository.findBySourceAndArticleNo(request.source(), request.articleNo())
        .orElseGet(() -> new Notice(request.source(), request.articleNo()));
    // 제목이나 본문이 바뀌었으면 예전 분석을 쓰지 않는다. 다시 분석하면 그 값으로 정해진다
    boolean isSameText = request.title().equals(notice.getTitle()) && request.content().equals(notice.getContent());
    notice.update(request);
    notice.resolve(isSameText ? findAnalysis(notice.getId()) : null);
    noticeRepository.save(notice);
  }
}
