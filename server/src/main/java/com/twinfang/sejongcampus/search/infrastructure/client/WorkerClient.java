package com.twinfang.sejongcampus.search.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.GraduationPlan;
import com.twinfang.sejongcampus.academic.core.GraduationPlan.Step;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.infrastructure.config.WorkerApiProperties;
import com.twinfang.sejongcampus.evaluation.core.SurveyForm.Question;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.timetable.core.WizardCondition;
import java.time.Duration;
import java.time.LocalDate;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

@Slf4j
@Component
public class WorkerClient {

  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(120);

  private final RestClient restClient;

  // exact는 물은 것에 답했는지다. 관련 안내나 문의처만 알렸으면 false다. 배포하는 동안 이전 워커의 답에는 없어 null일 수 있다
  public record Answer(boolean found, Boolean exact, List<Sentence> sentences, String nextAction) {
  }

  // sources는 보낸 문서의 1부터 시작하는 번호다
  public record Sentence(String text, List<Integer> sources) {
  }

  // 공지를 신청 마감일과 분야로 골라야 하는 질문이면 isList가 true다. 정하지 않은 값은 null이다.
  // asksFeature는 세종캠퍼스의 기능으로 할 수 있는 일을 묻는지다. 배포하는 동안 이전 워커의 답에는 없어 null일 수 있다
  public record NoticeCondition(boolean isList, LocalDate deadlineFrom, LocalDate deadlineTo, Interest category, Boolean asksFeature) {
  }

  // 추천할 글의 번호(보낸 순서, 1부터)와 이 학생에게 맞는 이유
  public record Pick(int number, String reason) {
  }

  // 글로 적은 바람을 시간표 조건으로 바꾼 것. unsupported는 조건으로 바꿀 수 없는 말이다
  public record TimetableWish(WizardCondition condition, List<String> addCourses, List<String> removeCourses, List<String> unsupported) {
  }

  // 강의평에 근거가 있는 답만 있다. 근거가 없는 의견은 빈 글자다
  public record EvaluationDraft(List<EvaluationAnswer> answers, String good, String improve) {
  }

  public record EvaluationAnswer(int number, String value) {
  }

  // 학생이 실제로 쓰는 별칭이 없는 과목은 aliases가 비어 있다
  public record CourseAliases(String courseName, List<String> aliases) {
  }

  private record CourseAliasRequest(List<String> courseNames) {
  }

  private record CourseAliasResponse(List<CourseAliases> courses) {
  }

  private record EvaluationDraftRequest(String review, List<Question> questions) {
  }

  private record TimetableWishRequest(String text, WizardCondition condition) {
  }

  private record PickRequest(String kind, String major, String careerGoal, List<String> documents) {
  }

  private record PickResponse(List<Pick> picks) {
  }

  private record PlanRequest(String document) {
  }

  private record PlanResponse(String headline, List<Step> steps) {
  }

  private record QuestionRequest(String question) {
  }

  private record MaskedQuestionResponse(String question) {
  }

  private record EmbeddingResponse(float[] embedding) {
  }

  // 검색에 쓸 글. 제목과 본문을 다르게 넘겨야 잘 맞는다
  public record Document(String title, String content) {
  }

  private record DocumentsRequest(List<Document> documents) {
  }

  private record DocumentEmbeddingsResponse(List<float[]> embeddings) {
  }

  private record ChatRequest(String question, List<String> documents, String systemPrompt) {
  }

  public WorkerClient(WorkerApiProperties properties) {
    // JDK HttpClient는 HTTP/2 전환을 시도해 uvicorn과 맞지 않으므로 HTTP/1.1만 쓰는 구현을 고른다
    SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
    requestFactory.setConnectTimeout(CONNECT_TIMEOUT);
    requestFactory.setReadTimeout(READ_TIMEOUT);
    this.restClient = RestClient.builder()
        .baseUrl(properties.baseUrl())
        .defaultHeader("X-API-Key", properties.apiKey())
        .requestFactory(requestFactory)
        .build();
  }

  // 개인정보를 [전화번호]처럼 가린 질문
  public String maskQuestion(String question) {
    return post("/questions/mask", new QuestionRequest(question), MaskedQuestionResponse.class).question();
  }

  public float[] embed(String question) {
    return post("/embeddings/question", new QuestionRequest(question), EmbeddingResponse.class).embedding();
  }

  // 보낸 순서대로 준다
  public List<float[]> embedDocuments(List<Document> documents) {
    return post("/embeddings/documents", new DocumentsRequest(documents), DocumentEmbeddingsResponse.class).embeddings();
  }

  public NoticeCondition readCondition(String question) {
    return post("/questions/condition", new QuestionRequest(question), NoticeCondition.class);
  }

  // systemPrompt가 null이면 워커가 저장된 답변 지침을 쓴다
  public Answer chat(String question, List<String> documents, String systemPrompt) {
    return post("/chat", new ChatRequest(question, documents, systemPrompt), Answer.class);
  }

  public List<Pick> pickPostings(String kind, String major, String careerGoal, List<String> documents) {
    return post("/recommendations", new PickRequest(kind, major, careerGoal, documents), PickResponse.class).picks();
  }

  public GraduationPlan planGraduation(String document) {
    PlanResponse response = post("/graduation-plans", new PlanRequest(document), PlanResponse.class);
    return new GraduationPlan(document, response.headline(), response.steps());
  }

  public TimetableWish readTimetableWish(String text, WizardCondition condition) {
    return post("/timetables/condition", new TimetableWishRequest(text, condition), TimetableWish.class);
  }

  public EvaluationDraft draftEvaluation(String review, List<Question> questions) {
    return post("/evaluation-drafts", new EvaluationDraftRequest(review, questions), EvaluationDraft.class);
  }

  public List<CourseAliases> createCourseAliases(List<String> courseNames) {
    return post("/course-aliases", new CourseAliasRequest(courseNames), CourseAliasResponse.class).courses();
  }

  private <T> T post(String path, Object body, Class<T> responseType) {
    try {
      return restClient.post().uri(path).body(body).retrieve().requiredBody(responseType);
    } catch (RestClientException e) {
      log.error("워커 호출 실패: {}", path, e);
      throw new CustomException(ErrorCode.AI_UNAVAILABLE);
    }
  }
}
