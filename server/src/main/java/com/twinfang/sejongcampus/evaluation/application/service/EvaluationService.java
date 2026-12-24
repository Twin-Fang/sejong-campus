package com.twinfang.sejongcampus.evaluation.application.service;

import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.academic.infrastructure.client.EvaluationClient;
import com.twinfang.sejongcampus.academic.infrastructure.client.EvaluationClient.Opened;
import com.twinfang.sejongcampus.academic.infrastructure.client.OpinionBoardClient;
import com.twinfang.sejongcampus.academic.infrastructure.client.OpinionBoardClient.Ready;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseReviewResponse;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository;
import com.twinfang.sejongcampus.evaluation.application.dto.request.SurveyRequest;
import com.twinfang.sejongcampus.evaluation.application.dto.response.EvaluationDraftResponse;
import com.twinfang.sejongcampus.evaluation.application.dto.response.EvaluationDraftResponse.Answer;
import com.twinfang.sejongcampus.evaluation.application.dto.response.EvaluationFormResponse;
import com.twinfang.sejongcampus.evaluation.core.EvaluationCourse;
import com.twinfang.sejongcampus.evaluation.core.EvaluationCourse.OpinionState;
import com.twinfang.sejongcampus.evaluation.core.EvaluationCourse.Survey;
import com.twinfang.sejongcampus.evaluation.core.EvaluationTerm;
import com.twinfang.sejongcampus.evaluation.core.Opinion;
import com.twinfang.sejongcampus.evaluation.core.SurveyForm;
import com.twinfang.sejongcampus.evaluation.core.SurveyForm.Question;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.EvaluationDraft;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Predicate;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 학교의 강의평가와 강의의견. 저장하지 않고 볼 때마다 학교에서 읽는다. 답과 의견은 로그에 남기지 않는다
@Slf4j
@Service
@RequiredArgsConstructor
public class EvaluationService {

  private static final String OVERALL_QUESTION = "전반적으로 만족";
  private static final int MAX_RATING = 5;

  private final SchoolSessionService schoolSessionService;
  private final EvaluationClient evaluationClient;
  private final OpinionBoardClient opinionBoardClient;
  private final CourseReviewRepository reviewRepository;
  private final WorkerClient workerClient;
  // 보냈지만 등록됐는지 알 수 없는 것. 두 번 등록되지 않게 다시 보내지 않는다
  private final Set<String> unconfirmed = ConcurrentHashMap.newKeySet();

  public EvaluationTerm getEvaluations(UUID memberId) {
    return schoolSessionService.call(memberId, session -> evaluationClient.open(session).evaluation());
  }

  public EvaluationFormResponse getForm(UUID memberId, String courseNumber, String section) {
    return new EvaluationFormResponse(readForms(memberId, courseNumber, section), findReview(memberId, courseNumber).isPresent());
  }

  // 별점은 전반적인 만족을 묻는 문항에만 쓰고, 나머지는 강의평에 근거가 있을 때만 채운다
  public EvaluationDraftResponse draft(UUID memberId, String courseNumber, String section) {
    CourseReviewResponse review = findReview(memberId, courseNumber).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    List<SurveyForm> forms = readForms(memberId, courseNumber, section).stream()
        .filter(form -> form.instructor().equals(review.instructor())).toList();
    List<Question> questions = forms.stream().flatMap(form -> form.questions().stream())
        .filter(question -> !isOverall(question)).toList();
    EvaluationDraft draft = workerClient.draftEvaluation(review.content(), questions);
    return new EvaluationDraftResponse(forms.stream().map(form -> new EvaluationDraftResponse.Survey(form.instructor(), Stream.concat(
        form.questions().stream().filter(this::isOverall)
            .map(question -> new Answer(question.number(), question.options().get(MAX_RATING - review.rating()).value())),
        draft.answers().stream().map(answer -> new Answer(answer.number(), answer.value()))).toList())).toList(),
        draft.good(), draft.improve());
  }

  public void submitSurvey(UUID memberId, String courseNumber, String section, SurveyRequest request) {
    Map<Integer, String> answers = request.answers().stream()
        .collect(Collectors.toMap(SurveyRequest.Answer::number, SurveyRequest.Answer::value, (first, second) -> second));
    Predicate<EvaluationCourse> done = course -> course.surveys().stream()
        .filter(survey -> survey.instructor().equals(request.instructor())).findFirst()
        .map(Survey::done).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    schoolSessionService.call(memberId, session -> submit(session, courseNumber, section, "survey:" + request.instructor(), done, opened -> {
      checkAnswers(evaluationClient.readForm(session, opened, courseNumber, section, request.instructor()), answers, request.written());
      return () -> evaluationClient.save(session, opened, courseNumber, section, request.instructor(), answers, request.written());
    }));
  }

  public void submitOpinion(UUID memberId, String courseNumber, String section, Opinion opinion) {
    if (!opinion.isLongEnough()) {
      throw new CustomException(ErrorCode.OPINION_TOO_SHORT);
    }
    Predicate<EvaluationCourse> done = course -> {
      if (course.opinion() == OpinionState.UNKNOWN) {
        throw new CustomException(ErrorCode.EVALUATION_UNCONFIRMED);
      }
      return course.opinion() == OpinionState.DONE;
    };
    schoolSessionService.call(memberId, session -> submit(session, courseNumber, section, "opinion", done, opened -> {
      Ready ready = opinionBoardClient.prepare(session, opened, courseNumber, section);
      return () -> opinionBoardClient.write(session, ready, opinion);
    }));
  }

  private interface Preparation {
    Runnable prepare(Opened opened);
  }

  // 보내기 직전에 상태를 다시 읽고, 한 번만 보낸 뒤, 학교 상태로 결과를 정한다
  private Void submit(SisSession session, String courseNumber, String section, String kind, Predicate<EvaluationCourse> done, Preparation preparation) {
    // 버튼을 두 번 눌러도 뒤의 요청은 앞에서 등록한 것을 보고 멈춘다
    synchronized (session) {
      Opened opened = openPeriod(session);
      if (done.test(findCourse(opened, courseNumber, section))) {
        throw new CustomException(ErrorCode.EVALUATION_ALREADY_DONE);
      }
      String key = String.join(":", session.studentId(), String.valueOf(opened.evaluation().term()), courseNumber, section, kind);
      if (unconfirmed.contains(key)) {
        throw new CustomException(ErrorCode.EVALUATION_UNCONFIRMED);
      }
      Runnable send = preparation.prepare(opened);
      unconfirmed.add(key);
      try {
        send.run();
      } catch (RuntimeException e) {
        // 학교가 받은 뒤에 끊겼을 수도 있어 아래에서 상태로 판단한다
        log.warn("강의평가를 보낸 뒤 답을 받지 못했습니다: {}", e.getClass().getSimpleName());
      }
      if (!isDone(session, courseNumber, section, done)) {
        throw new CustomException(ErrorCode.EVALUATION_UNCONFIRMED);
      }
      unconfirmed.remove(key);
      return null;
    }
  }

  private boolean isDone(SisSession session, String courseNumber, String section, Predicate<EvaluationCourse> done) {
    try {
      return done.test(findCourse(evaluationClient.open(session), courseNumber, section));
    } catch (RuntimeException e) {
      log.warn("강의평가를 보낸 뒤 상태를 읽지 못했습니다: {}", e.getClass().getSimpleName());
      return false;
    }
  }

  private List<SurveyForm> readForms(UUID memberId, String courseNumber, String section) {
    return schoolSessionService.call(memberId, session -> {
      Opened opened = openPeriod(session);
      return findCourse(opened, courseNumber, section).surveys().stream().filter(survey -> !survey.done())
          .map(survey -> evaluationClient.readForm(session, opened, courseNumber, section, survey.instructor())).toList();
    });
  }

  private Opened openPeriod(SisSession session) {
    Opened opened = evaluationClient.open(session);
    if (!opened.evaluation().open()) {
      throw new CustomException(ErrorCode.EVALUATION_CLOSED);
    }
    return opened;
  }

  private EvaluationCourse findCourse(Opened opened, String courseNumber, String section) {
    return opened.evaluation().courses().stream()
        .filter(course -> course.courseNumber().equals(courseNumber) && course.section().equals(section)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void checkAnswers(SurveyForm form, Map<Integer, String> answers, List<String> written) {
    boolean complete = !form.questions().isEmpty() && form.questions().stream().allMatch(question ->
        question.options().stream().anyMatch(option -> option.value().equals(answers.get(question.number()))));
    if (!complete || written.size() != form.written().size()) {
      throw new CustomException(ErrorCode.SURVEY_INCOMPLETE);
    }
  }

  private boolean isOverall(Question question) {
    return question.text().contains(OVERALL_QUESTION) && question.options().size() == MAX_RATING;
  }

  private Optional<CourseReviewResponse> findReview(UUID memberId, String courseNumber) {
    return reviewRepository.findMine(memberId).stream().filter(review -> review.courseNumber().equals(courseNumber)).findFirst();
  }
}
