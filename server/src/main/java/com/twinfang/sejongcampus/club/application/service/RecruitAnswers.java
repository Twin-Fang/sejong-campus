package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitQuestionKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

/** 모집 지원서와 행사 참석 신청서의 답을 확인한다. 사진은 붙일 때 확인한다 */
final class RecruitAnswers {

  private RecruitAnswers() {
  }

  /** 질문에 맞는 답인지 확인하고, 저장할 답을 질문 순서로 준다 */
  static List<RecruitAnswer> check(List<RecruitQuestion> questions, List<RecruitAnswer> submitted) {
    Map<UUID, RecruitAnswer> answers = submitted.stream()
        .collect(Collectors.toMap(RecruitAnswer::questionId, Function.identity(), (first, second) -> second));
    if (!questions.stream().map(RecruitQuestion::id).toList().containsAll(answers.keySet())) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_CHANGED);
    }
    questions.forEach(question -> check(question, answers.get(question.id())));
    return questions.stream().map(RecruitQuestion::id).filter(answers::containsKey).map(answers::get).toList();
  }

  private static void check(RecruitQuestion question, RecruitAnswer answer) {
    if (answer == null) {
      if (question.required()) {
        throw invalid(question, "에 꼭 답해 주세요.");
      }
      return;
    }
    if (question.kind() != RecruitQuestionKind.MULTIPLE_CHOICE && answer.values().size() > 1) {
      throw invalid(question, "은 답을 하나만 보내 주세요.");
    }
    if (question.kind() == RecruitQuestionKind.PHOTO) {
      return;
    }
    if (question.kind().isChoice() ? !question.options().containsAll(answer.values())
        : answer.values().getFirst().length() > question.kind().getMaxLength()) {
      throw invalid(question, question.kind().isChoice() ? "은 보기에서 골라 주세요." : "은 %,d자까지 쓸 수 있어요.".formatted(question.kind().getMaxLength()));
    }
  }

  private static CustomException invalid(RecruitQuestion question, String message) {
    return new CustomException(ErrorCode.INVALID_REQUEST, "'%s' 질문%s".formatted(question.content(), message));
  }
}
