package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse;
import com.twinfang.sejongcampus.cafeteria.application.service.CafeteriaService;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusScheduleResponse;
import com.twinfang.sejongcampus.campus.application.service.CampusScheduleService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditStatus;
import com.twinfang.sejongcampus.credit.core.QuestionPayment;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository.MatchedProfessor;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import com.twinfang.sejongcampus.schoolpage.infrastructure.repository.SchoolPageRepository.MatchedPage;
import com.twinfang.sejongcampus.schoolpage.infrastructure.repository.SchoolPageRepository;
import com.twinfang.sejongcampus.search.application.dto.response.QuestionHistoryResponse;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.ListReason;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Sentence;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Source;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.SourceStatus;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Status;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Step;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import com.twinfang.sejongcampus.search.core.FeatureGuide;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.Answer;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.NoticeCondition;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import com.twinfang.sejongcampus.search.infrastructure.entity.AnswerComparison;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerComparisonRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerFeedbackRepository.AnswerFeedback;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerFeedbackRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerReportRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository.MatchedChunk;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ThreadLocalRandom;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 워커 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Slf4j
@Service
@RequiredArgsConstructor
public class SearchService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 교수를 묻는 질문이면 공지가 아무리 많아도 가까운 교수를 이만큼은 넣는다
  private static final Pattern PROFESSOR_QUESTION = Pattern.compile("교수|연구실");
  private static final int PROFESSOR_LIMIT = 5;
  // 식당을 묻는 질문이면 메뉴와 영업시간을 자료에 넣는다
  private static final Pattern FOOD_QUESTION = Pattern.compile(
      "식당|학식|학관|메뉴|식단|점심|저녁|아침|조식|중식|석식|밥|먹|팔아|파는|팔고|판매|계절밥상|진관|나루또|아지오|김밥|빅베어|찌|까스|우동|라면|덮밥|냉면");
  // 날짜를 묻는 질문이면 학사일정을 자료에 넣는다
  private static final Pattern SCHEDULE_QUESTION = Pattern.compile(
      "언제|기간|일정|날짜|며칠|마감|개강|종강|방학|시험|중간고사|기말고사|성적|강의평가|수강|등록|휴학|복학|계절학기|졸업|학위수여|입학식|전과");
  private static final String SCHEDULE_URL = "https://www.sejong.ac.kr/kor/academics/academic-calendar.do";
  private static final int DEADLINE_NOTICE_LIMIT = 30;
  // 새 지침의 답이 늦으면 학생이 기다리지 않게 지금 지침의 답만 보여 준다
  private static final int CANDIDATE_TIMEOUT_SECONDS = 20;

  private final NoticeChunkRepository noticeChunkRepository;
  private final ProfessorRepository professorRepository;
  private final WorkerClient workerClient;
  private final CreditService creditService;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final AnswerReportRepository answerReportRepository;
  private final AnswerFeedbackRepository answerFeedbackRepository;
  private final AnswerComparisonRepository answerComparisonRepository;
  private final SettingService settingService;
  private final CafeteriaService cafeteriaService;
  private final CampusScheduleService campusScheduleService;
  private final SchoolPageRepository schoolPageRepository;

  public SearchResponse search(UUID memberId, String originalQuestion) {
    // 원문은 여기까지만 쓴다. 외부 AI, 검색, 질문 기록에는 가린 질문만 넘긴다
    String question = workerClient.maskQuestion(originalQuestion);
    LocalDateTime now = LocalDateTime.now(SEOUL);
    CompletableFuture<NoticeCondition> condition = CompletableFuture.supplyAsync(() -> readCondition(question));
    float[] embedding = workerClient.embed(question);
    int chunkLimit = settingService.getInt(SettingDefinition.SEARCH_CHUNK_LIMIT);
    List<MatchedProfessor> professors = professorRepository.findMatched(question, embedding,
        PROFESSOR_QUESTION.matcher(question).find() ? PROFESSOR_LIMIT : 0, chunkLimit);
    List<List<MatchedChunk>> notices = findNotices(embedding, now, chunkLimit,
        findByDeadline(condition.join(), now));
    List<CafeteriaResponse> cafeterias = findCafeterias(question);
    List<CampusScheduleResponse> schedules = findSchedules(question);
    List<MatchedPage> pages = schoolPageRepository.findNearest(embedding, chunkLimit);
    List<Source> sources = new ArrayList<>();
    if (!schedules.isEmpty()) {
      sources.add(new Source("s1", null, "학사일정", SCHEDULE_URL, SourceStatus.CURRENT, null, "세종대학교 누리집"));
    }
    cafeterias.forEach(cafeteria -> sources.add(toSource(sources.size() + 1, cafeteria)));
    professors.forEach(professor -> sources.add(toSource(sources.size() + 1, professor)));
    notices.forEach(notice -> sources.add(toSource(sources.size() + 1, notice.getFirst())));
    pages.forEach(page -> sources.add(toSource(sources.size() + 1, page)));
    // 답을 만들지 않고 목록만 줄 때는 기능이 모두 나열되지 않게 뺀다
    if (isOverDailyAnswers()) {
      return listOnly(ListReason.BUDGET, sources, memberId);
    }
    Optional<QuestionPayment> payment = creditService.payForQuestion(memberId);
    if (payment.isEmpty()) {
      return listOnly(ListReason.DAILY_LIMIT, sources, memberId);
    }

    // 공지 질문의 답이 흐려지지 않고 비용도 늘지 않게, 기능을 묻는 질문에만 기능 설명을 넣는다
    List<FeatureGuide> features = Boolean.TRUE.equals(condition.join().asksFeature()) ? List.of(FeatureGuide.values()) : List.of();
    features.forEach(feature -> sources.add(toSource(sources.size() + 1, feature)));
    Set<String> featureSids = sources.subList(sources.size() - features.size(), sources.size()).stream()
        .map(Source::sid).collect(Collectors.toSet());
    boolean charged = true;
    try {
      List<String> documents = Stream.of(toScheduleDocuments(schedules).stream(), cafeterias.stream().map(this::toDocument),
          professors.stream().map(this::toDocument), notices.stream().map(this::toDocument),
          pages.stream().map(this::toDocument),
          features.stream().map(this::toDocument))
          .flatMap(Function.identity()).toList();
      String currentPrompt = settingService.getText(SettingDefinition.CHAT_SYSTEM_PROMPT);
      Optional<String> candidatePrompt = pickCandidatePrompt(currentPrompt);
      // 오래 걸리는 호출이 공용 풀을 채우면 다른 학생의 마감일 검색까지 늦어져 가상 스레드에서 부른다
      CompletableFuture<Optional<Answer>> candidate = CompletableFuture.supplyAsync(
          () -> candidatePrompt.flatMap(prompt -> chatWithCandidate(question, documents, prompt)), Thread::startVirtualThread)
          .completeOnTimeout(Optional.empty(), CANDIDATE_TIMEOUT_SECONDS, TimeUnit.SECONDS);
      Answer answer = workerClient.chat(question, documents, null);
      List<Source> cited = findCited(answer, sources);
      // 찾지 못한 답은 고를 것이 없어 둘 다 답했을 때만 비교한다
      Answer other = cited.isEmpty() ? null
          : candidate.join().filter(found -> !findCited(found, sources).isEmpty()).orElse(null);
      // 물은 답을 찾지 못했거나 우리 기능만 안내한 답에는 크레딧을 받지 않는다. 두 답변을 보여 주면 둘 다 그래야 한다
      if (cited.isEmpty() || isFree(answer, sources, featureSids) && (other == null || isFree(other, sources, featureSids))) {
        // 아래에서 실패해도 catch가 두 번 돌려주지 않게 먼저 표시한다
        charged = false;
        creditService.refundQuestion(payment.get());
      }
      CreditStatus credit = creditService.getStatus(memberId);
      SearchResponse response = toResponse(answer, sources, featureSids, credit);
      UUID historyId = questionHistoryRepository.save(new QuestionHistory(memberId, question, response)).getId();
      if (other == null) {
        return response.withHistory(historyId, null, credit.freeQuestions());
      }
      SearchResponse alternative = toResponse(other, sources, featureSids, credit);
      answerComparisonRepository.save(
          new AnswerComparison(historyId, currentPrompt, candidatePrompt.orElseThrow(), response, alternative));
      return response.withHistory(historyId, alternative, credit.freeQuestions());
    } catch (RuntimeException e) {
      if (charged) {
        creditService.refundQuestion(payment.get());
      }
      throw e;
    }
  }

  private boolean isFree(Answer answer, List<Source> sources, Set<String> featureSids) {
    return Boolean.FALSE.equals(answer.exact()) || isFeatureOnly(answer, sources, featureSids);
  }

  // 출처 없는 문장이 섞이면 기능 안내로만 답했는지 알 수 없어 크레딧을 받는다
  private boolean isFeatureOnly(Answer answer, List<Source> sources, Set<String> featureSids) {
    return answer.sentences().stream().noneMatch(sentence -> sentence.sources().isEmpty())
        && findCited(answer, sources).stream().allMatch(source -> featureSids.contains(source.sid()));
  }

  // 새 지침이 등록돼 있으면 정한 비율의 질문에만 준다
  private Optional<String> pickCandidatePrompt(String currentPrompt) {
    return settingService.findCandidatePrompt(currentPrompt)
        .filter(prompt -> ThreadLocalRandom.current().nextInt(100) < settingService.getInt(SettingDefinition.CHAT_COMPARE_PERCENT));
  }

  // 새 지침으로 답하지 못해도 지금 지침의 답은 보여 줄 수 있어 질문 전체를 실패시키지 않는다. 실패는 WorkerClient가 로그로 남긴다
  private Optional<Answer> chatWithCandidate(String question, List<String> documents, String prompt) {
    try {
      return Optional.of(workerClient.chat(question, documents, prompt));
    } catch (CustomException e) {
      return Optional.empty();
    }
  }

  // 크레딧은 쌓이므로 학생마다 쓰는 양과 별개로 하루 AI 비용을 막는다. 두 답변을 만든 질문은 두 번으로 센다
  private boolean isOverDailyAnswers() {
    return countAnswersToday() >= settingService.getInt(SettingDefinition.CHAT_DAILY_ANSWERS);
  }

  public long countAnswersToday() {
    Instant today = LocalDate.now(SEOUL).atStartOfDay(SEOUL).toInstant();
    return questionHistoryRepository.countByCreatedAtGreaterThanEqual(today)
        + answerComparisonRepository.countByCreatedAtGreaterThanEqual(today);
  }

  // AI가 고르지 않는 목록이라 마감된 공지를 뒤로 보낸다
  private SearchResponse listOnly(ListReason reason, List<Source> sources, UUID memberId) {
    return SearchResponse.listOnly(reason, sources.stream().sorted(Comparator.comparing(Source::status)).toList(),
        creditService.getStatus(memberId));
  }

  // 화면에 이어서 보여 주도록 오래된 질문부터 준다
  public List<QuestionHistoryResponse> getHistory(UUID memberId) {
    List<QuestionHistory> histories = questionHistoryRepository.findTop30ByMemberIdOrderByCreatedAtDesc(memberId).reversed();
    List<UUID> ids = histories.stream().map(QuestionHistory::getId).toList();
    Set<UUID> reported = answerReportRepository.findReportedIds(ids);
    Map<UUID, AnswerFeedback> feedbacks = answerFeedbackRepository.findByIds(ids).stream()
        .collect(Collectors.toMap(AnswerFeedback::questionHistoryId, Function.identity()));
    return histories.stream()
        .map(history -> QuestionHistoryResponse.of(history, reported.contains(history.getId()), feedbacks.get(history.getId())))
        .toList();
  }

  // 답이 근거로 든 자료. 답을 찾지 못했으면 비어 있다
  private List<Source> findCited(Answer answer, List<Source> sources) {
    if (!answer.found()) {
      return List.of();
    }
    return IntStream.rangeClosed(1, sources.size())
        .filter(number -> answer.sentences().stream().anyMatch(sentence -> sentence.sources().contains(number)))
        .mapToObj(number -> sources.get(number - 1))
        .toList();
  }

  private SearchResponse toResponse(Answer answer, List<Source> sources, Set<String> featureSids, CreditStatus credit) {
    List<Source> cited = findCited(answer, sources);
    // 출처를 댈 수 없는 답은 보여 주지 않는다
    if (cited.isEmpty()) {
      return SearchResponse.notFound(credit);
    }
    List<Sentence> sentences = answer.sentences().stream()
        .map(sentence -> new Sentence(sentence.text(), sentence.sources().stream()
            .filter(number -> number >= 1 && number <= sources.size())
            .map(number -> sources.get(number - 1).sid())
            .toList()))
        .toList();
    // 기능 설명은 찾은 것이 아니라 늘 모두 넣는 것이라 답에 쓴 것만 센다
    long found = sources.stream().filter(source -> !featureSids.contains(source.sid()) || cited.contains(source)).count();
    List<Step> steps = List.of(new Step("찾은 자료", (int) found), new Step("답에 쓴 자료", cited.size()));
    return SearchResponse.answered(sentences, answer.nextAction(), cited, steps, credit);
  }

  // 공지 하나에서 여러 조각이 걸리면 한 공지로 묶는다. 마감일로 찾은 공지는 뜻으로 찾지 못한 것만 더한다
  private List<List<MatchedChunk>> findNotices(float[] embedding, LocalDateTime now, int chunkLimit,
      List<MatchedChunk> deadlineNotices) {
    Map<UUID, List<MatchedChunk>> notices = noticeChunkRepository.findNearest(embedding, now, chunkLimit).stream()
        .collect(Collectors.groupingBy(MatchedChunk::noticeId, LinkedHashMap::new, Collectors.toList()));
    if (!notices.isEmpty()) {
      notices.putAll(noticeChunkRepository.findNewestVersions(List.copyOf(notices.keySet()), embedding).stream()
          .collect(Collectors.groupingBy(MatchedChunk::noticeId, LinkedHashMap::new, Collectors.toList())));
    }
    deadlineNotices.forEach(notice -> notices.putIfAbsent(notice.noticeId(), List.of(notice)));
    return new ArrayList<>(notices.values());
  }

  // 조건을 읽지 못해도 뜻으로 찾은 공지로 답할 수 있어 질문 전체를 실패시키지 않는다. 기능 질문인지 모르므로 기능 설명은 넣는다
  private NoticeCondition readCondition(String question) {
    try {
      return workerClient.readCondition(question);
    } catch (CustomException e) {
      return new NoticeCondition(false, null, null, null, true);
    }
  }

  private List<MatchedChunk> findByDeadline(NoticeCondition condition, LocalDateTime now) {
    if (!condition.isList()) {
      return List.of();
    }
    LocalDate from = condition.deadlineFrom() == null ? now.toLocalDate() : condition.deadlineFrom();
    return noticeChunkRepository.findByDeadline(from, condition.deadlineTo(), condition.category(), now,
        DEADLINE_NOTICE_LIMIT);
  }

  private Source toSource(int number, MatchedChunk notice) {
    boolean expired = isClosed(notice);
    return new Source("s" + number, notice.noticeId(), notice.title(), notice.url(),
        expired ? SourceStatus.EXPIRED : SourceStatus.CURRENT, notice.category(), null);
  }

  private Source toSource(int number, MatchedProfessor professor) {
    String description = professor.office().isEmpty() ? professor.department()
        : professor.department() + " · " + professor.office();
    return new Source("s" + number, null, professor.name() + " " + professor.position(), professor.sourceUrl(),
        SourceStatus.CURRENT, null, description);
  }

  // 학교 누리집에서 메뉴를 받지 못해도 공지로는 답할 수 있어 질문 전체를 실패시키지 않는다
  private List<CafeteriaResponse> findCafeterias(String question) {
    if (!FOOD_QUESTION.matcher(question).find()) {
      return List.of();
    }
    try {
      return cafeteriaService.getCafeterias();
    } catch (RuntimeException e) {
      log.warn("식당 정보를 받지 못했습니다: {}", e.getClass().getSimpleName());
      return List.of();
    }
  }

  // 학교 누리집에서 일정을 받지 못해도 다른 자료로 답할 수 있어 질문 전체를 실패시키지 않는다
  private List<CampusScheduleResponse> findSchedules(String question) {
    if (!SCHEDULE_QUESTION.matcher(question).find()) {
      return List.of();
    }
    try {
      return campusScheduleService.getSchedules();
    } catch (RuntimeException e) {
      log.warn("학사일정을 받지 못했습니다: {}", e.getClass().getSimpleName());
      return List.of();
    }
  }

  private List<String> toScheduleDocuments(List<CampusScheduleResponse> schedules) {
    if (schedules.isEmpty()) {
      return List.of();
    }
    return List.of("세종대학교 학사일정(대학원은 일정이 다를 수 있음)\n" + schedules.stream()
        .map(schedule -> "%s ~ %s: %s".formatted(schedule.from(), schedule.to(), schedule.title()))
        .collect(Collectors.joining("\n")));
  }

  private Source toSource(int number, MatchedPage page) {
    return new Source("s" + number, null, page.title(), page.url(), SourceStatus.CURRENT, null, "학교 안내");
  }

  private String toDocument(MatchedPage page) {
    return """
        학교 누리집 안내: %s

        %s""".formatted(page.title(), page.content());
  }

  // 출처를 누르면 앱의 식당 화면으로 간다
  private Source toSource(int number, CafeteriaResponse cafeteria) {
    return new Source("s" + number, null, cafeteria.name(), "/cafeteria", SourceStatus.CURRENT, null,
        cafeteria.building() + " " + cafeteria.floor());
  }

  // 출처를 누르면 그 기능의 화면으로 간다
  private Source toSource(int number, FeatureGuide feature) {
    return new Source("s" + number, null, feature.getTitle(), feature.getPath(), SourceStatus.CURRENT, null, feature.getSummary());
  }

  private String toDocument(FeatureGuide feature) {
    return """
        세종캠퍼스 앱과 웹의 기능: %s
        하는 일: %s
        쓰는 법: %s
        로그인: %s""".formatted(feature.getTitle(), feature.getSummary(),
        feature == FeatureGuide.CREDIT ? feature.getGuide() + " " + creditService.describeAmounts() : feature.getGuide(),
        feature.isLoginRequired() ? "해야 쓸 수 있음(질문한 학생은 이미 로그인했음)" : "하지 않아도 볼 수 있음");
  }

  private String toDocument(CafeteriaResponse cafeteria) {
    String menus = cafeteria.menus().stream()
        .map(menu -> (menu.date() == null ? "" : menu.date() + " " + menu.meal() + ": ") + menu.name()
            + (menu.price().isEmpty() ? "" : " " + menu.price() + "원"))
        .collect(Collectors.joining("\n"));
    return """
        교내 식당: %s
        위치: %s %s
        학기중 영업시간: %s
        방학중 영업시간: %s
        메뉴판(품절 여부는 알 수 없음. 질문의 메뉴 이름은 줄임말일 수 있음):
        %s""".formatted(cafeteria.name(), cafeteria.building(), cafeteria.floor(), cafeteria.semesterHours(),
        cafeteria.vacationHours(), menus.isEmpty() ? "메뉴 자료 없음" : menus);
  }

  // 워커의 답변 지침은 공지만 다루므로 교수에게 필요한 안내는 자료에 적는다
  private String toDocument(MatchedProfessor professor) {
    return """
        교수: %s
        직급: %s
        학과: %s
        세부 전공: %s
        연구분야: %s
        연구실 위치: %s
        최종학위: %s
        홈페이지: %s
        이메일, 전화번호: 학과 교수진 페이지에서 볼 수 있음""".formatted(professor.name(), professor.position(), professor.department(),
        orNone(professor.major()), orNone(professor.researchField()),
        professor.office().isEmpty() ? "학과 페이지에 나와 있지 않아 학과 사무실에 문의해야 함" : professor.office(),
        orNone(professor.degree()), orNone(professor.homepageUrl()));
  }

  private String orNone(String value) {
    return value == null || value.isEmpty() ? "학과 페이지에 없음" : value;
  }

  private boolean isClosed(MatchedChunk notice) {
    return ApplyPeriod.isClosed(notice.applyEnd(), notice.applyEndTime());
  }

  // 워커는 오늘 날짜만 알아 시각이 지난 공지를 가려내지 못하므로 마감됐는지를 함께 적는다
  private String deadline(MatchedChunk notice) {
    if (notice.applyEnd() == null) {
      return "모름";
    }
    String time = notice.applyEndTime() == null ? "" : " " + notice.applyEndTime();
    return notice.applyEnd() + time + (isClosed(notice) ? " (마감됨)" : "");
  }

  private String toDocument(List<MatchedChunk> chunks) {
    MatchedChunk notice = chunks.getFirst();
    return """
        제목: %s
        부서: %s
        게시일: %s
        신청 기간: %s ~ %s

        %s""".formatted(notice.title(), notice.department(), notice.publishedAt(),
        notice.applyStart() == null ? "모름" : notice.applyStart(), deadline(notice),
        chunks.stream().map(MatchedChunk::content).collect(Collectors.joining("\n...\n")));
  }
}
