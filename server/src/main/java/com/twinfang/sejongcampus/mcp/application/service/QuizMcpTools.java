package com.twinfang.sejongcampus.mcp.application.service;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.mcp.core.McpScope;
import com.twinfang.sejongcampus.mcp.infrastructure.config.McpAddress;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRequest;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResponse.Missing;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResponse;
import com.twinfang.sejongcampus.quiz.application.service.QuizService;
import com.twinfang.sejongcampus.quiz.core.QuizKind;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import io.modelcontextprotocol.spec.McpSchema.CallToolResult;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.ai.mcp.annotation.McpTool.McpAnnotations;
import org.springframework.ai.mcp.annotation.McpTool;
import org.springframework.ai.mcp.annotation.McpToolParam;
import org.springframework.stereotype.Component;

/** 학생이 자기 AI로 퀴즈 초안을 만드는 도구. 지우기, 완성, 방 열기는 학생이 화면에서 직접 하도록 도구로 주지 않는다. 설명은 AI가 읽는다 */
@Component
@RequiredArgsConstructor
public class QuizMcpTools {

  private static final String QUESTIONS = """
      문제의 목록. 한 번에 50개까지 넣는다. 종류(kind)는 세 가지다.
      OX: answers는 ["O"]나 ["X"]. choices는 넣지 않는다.
      CHOICE(객관식): choices에 보기 2~4개를 넣고, answers에는 정답 보기의 번호 하나를 1부터 센 글자로 넣는다. 두 번째 보기가 정답이면 ["2"]. 보기의 글을 넣지 않는다.
      SHORT(단답형): answers에 정답으로 인정할 답을 1~10개 넣는다. 띄어쓰기와 대소문자는 채점할 때 보지 않으므로 다른 표기만 더한다. 예: ["큐", "queue"].""";
  private static final String RESULT = """
       결과의 missing은 완성하기 전에 채워야 하는 것이고, 비어 있지 않으면 update_quiz로 고친다. \
      사진은 이 도구로 넣을 수 없고 학생이 editUrl의 화면에서 넣는다. \
      끝나면 editUrl을 학생에게 보여 주고, 문제와 정답을 확인한 뒤 완성하라고 알린다.""";

  private final QuizService quizService;
  private final McpToolRunner runner;
  private final McpAddress address;

  /** 받은 퀴즈의 문제를 그대로 돌려보내 고칠 수 있게 결과에도 쓴다. 없는 값은 빼야 도구가 받는 모양과 같다 */
  @JsonInclude(JsonInclude.Include.NON_NULL)
  public record Question(
      @McpToolParam(description = "OX, CHOICE(객관식), SHORT(단답형) 가운데 하나") QuizKind kind,
      @McpToolParam(description = "문제. 200자까지") String text,
      @McpToolParam(required = false, description = "CHOICE의 보기 2~4개. 하나에 60자까지. 번호는 붙이지 않는다") List<String> choices,
      @McpToolParam(description = "정답. OX는 O나 X 하나, CHOICE는 1부터 센 보기 번호 하나, SHORT는 인정할 답 1~10개(하나에 30자까지)") List<String> answers,
      @McpToolParam(required = false, description = "푸는 시간(초). 10, 20, 30, 45, 60 가운데 하나. 넣지 않으면 20") Integer seconds,
      @McpToolParam(required = false, description = "정답과 함께 보일 해설. 300자까지") String explanation,
      @McpToolParam(required = false, description = "학생이 화면에서 넣은 사진의 id. 새로 만들 때는 넣지 않는다. 고칠 때 get_quiz에서 받은 값을 그대로 돌려보내야 사진이 남는다")
      UUID imageId) {
  }

  public record Result(String editUrl, UUID id, String title, boolean completed, List<Missing> missing, List<Question> questions) {
  }

  @McpTool(name = "list_my_quizzes", title = "내 퀴즈 목록",
      description = "학생이 만든 퀴즈의 목록을 최근에 고친 것부터 준다. 문제의 내용은 get_quiz로 본다.",
      annotations = @McpAnnotations(title = "내 퀴즈 목록", readOnlyHint = true, destructiveHint = false, idempotentHint = true, openWorldHint = false))
  public CallToolResult listMyQuizzes() {
    return runner.run(McpScope.QUIZ_READ, quizService::getQuizzes);
  }

  @McpTool(name = "get_quiz", title = "퀴즈 보기", description = "학생이 만든 퀴즈 하나의 문제, 보기, 정답, 해설을 모두 준다.",
      annotations = @McpAnnotations(title = "퀴즈 보기", readOnlyHint = true, destructiveHint = false, idempotentHint = true, openWorldHint = false))
  public CallToolResult getQuiz(@McpToolParam(description = "퀴즈의 id") String quizId) {
    return runner.run(McpScope.QUIZ_READ, memberId -> toResult(quizService.getQuiz(memberId, parseId(quizId))));
  }

  @McpTool(name = "create_quiz", title = "퀴즈 초안 만들기",
      description = "새 퀴즈의 초안을 만든다. 모든 문제를 questions에 담아 한 번에 만든다. 부를 때마다 새 퀴즈가 생기므로, 만든 것을 고칠 때는 update_quiz를 쓴다." + RESULT,
      annotations = @McpAnnotations(title = "퀴즈 초안 만들기", destructiveHint = false, openWorldHint = false))
  public CallToolResult createQuiz(@McpToolParam(description = "퀴즈의 제목. 40자까지") String title, @McpToolParam(description = QUESTIONS) List<Question> questions) {
    return runner.run(McpScope.QUIZ_WRITE, memberId -> toResult(quizService.create(memberId, toRequest(title, questions))));
  }

  @McpTool(name = "update_quiz", title = "퀴즈 고치기",
      description = "퀴즈의 제목과 문제를 보낸 것으로 모두 바꾼다. 보내지 않은 문제는 사라지므로, 먼저 get_quiz로 지금 내용을 받아 고치지 않을 문제까지 함께 보낸다. 완성한 퀴즈를 고치면 다시 만드는 중이 되어, 학생이 확인하고 완성해야 새 방을 열 수 있다." + RESULT,
      annotations = @McpAnnotations(title = "퀴즈 고치기", idempotentHint = true, openWorldHint = false))
  public CallToolResult updateQuiz(@McpToolParam(description = "고칠 퀴즈의 id") String quizId, @McpToolParam(description = "퀴즈의 제목. 40자까지") String title,
      @McpToolParam(description = QUESTIONS) List<Question> questions) {
    return runner.run(McpScope.QUIZ_WRITE, memberId -> toResult(quizService.updateAsDraft(memberId, parseId(quizId), toRequest(title, questions))));
  }

  // 서비스는 어느 문제의 시간이 틀렸는지 알리지 않아서 여기서 먼저 본다
  private QuizRequest toRequest(String title, List<Question> questions) {
    String wrong = IntStream.range(0, questions.size())
        .filter(it -> questions.get(it).seconds() != null && !QuizQuestion.SECONDS.contains(questions.get(it).seconds()))
        .mapToObj(it -> "questions[" + it + "].seconds").collect(Collectors.joining(", "));
    if (!wrong.isEmpty()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, wrong + ": 푸는 시간은 10, 20, 30, 45, 60 가운데 하나여야 해요.");
    }
    return new QuizRequest(title, questions.stream()
        .map(it -> new QuizQuestion(it.kind(), it.text(), it.imageId(), it.explanation(), it.choices(), it.answers(), it.seconds())).toList(), null);
  }

  private Result toResult(QuizResponse quiz) {
    return new Result(address.quizEdit(quiz.id()), quiz.id(), quiz.title(), quiz.completed(), quiz.missing(), quiz.questions().stream()
        .map(it -> new Question(it.kind(), it.text(), it.choices(), it.answers(), it.seconds(), it.explanation(), it.imageId())).toList());
  }

  private UUID parseId(String id) {
    try {
      return UUID.fromString(id);
    } catch (IllegalArgumentException e) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }
}
