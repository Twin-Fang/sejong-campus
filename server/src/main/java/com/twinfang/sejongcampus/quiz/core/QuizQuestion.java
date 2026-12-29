package com.twinfang.sejongcampus.quiz.core;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.text.Normalizer;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.IntStream;

/**
 * 문제 하나. 만드는 중에는 빠진 것이 있어도 된다.
 * answers는 OX면 O나 X 하나, CHOICE면 1부터 세는 보기의 번호 하나, SHORT면 인정할 답 모두다
 */
public record QuizQuestion(
    @NotNull(message = "문제의 종류를 골라 주세요.") QuizKind kind,
    @Size(max = 200, message = "문제는 200자까지 적을 수 있어요.") String text,
    UUID imageId,
    @Size(max = 300, message = "해설은 300자까지 적을 수 있어요.") String explanation,
    @Size(max = MAX_CHOICES, message = "보기는 4개까지 넣을 수 있어요.") List<@NotNull @Size(max = 60, message = "보기는 60자까지 적을 수 있어요.") String> choices,
    @Size(max = 10, message = "인정할 답은 10개까지 적을 수 있어요.") List<@NotNull @Size(max = MAX_ANSWER_LENGTH, message = "답은 30자까지 적을 수 있어요.") String> answers,
    Integer seconds) {

  public static final int MAX_ANSWER_LENGTH = 30;
  public static final Set<Integer> SECONDS = Set.of(10, 20, 30, 45, 60);
  private static final int DEFAULT_SECONDS = 20;
  private static final int MIN_CHOICES = 2;
  private static final int MAX_CHOICES = 4;

  public QuizQuestion {
    text = text == null ? "" : text;
    explanation = explanation == null ? "" : explanation;
    choices = choices == null ? List.of() : choices;
    answers = answers == null ? List.of() : answers;
    seconds = seconds == null ? DEFAULT_SECONDS : seconds;
  }

  /** 완성하려면 채워야 하는 것. 다 채웠으면 비어 있다 */
  public Optional<String> findMissing(int number) {
    if (text.isBlank()) {
      return Optional.of(number + "번 문제를 적어 주세요.");
    }
    if (kind == QuizKind.CHOICE && (choices.size() < MIN_CHOICES || choices.stream().anyMatch(String::isBlank))) {
      return Optional.of(number + "번 문제의 보기를 모두 적어 주세요.");
    }
    if (answers.isEmpty() || !answers.stream().allMatch(this::isAnswerable) || kind != QuizKind.SHORT && answers.size() > 1) {
      return Optional.of(number + "번 문제의 정답을 " + (kind == QuizKind.SHORT ? "적어" : "골라") + " 주세요.");
    }
    return Optional.empty();
  }

  /** 이 문제에 낼 수 있는 답인지만 본다. 맞았는지는 알리지 않는다 */
  public boolean isAnswerable(String answer) {
    return switch (kind) {
      case OX, CHOICE -> options().contains(answer);
      case SHORT -> !plain(answer).isEmpty() && answer.length() <= MAX_ANSWER_LENGTH;
    };
  }

  /** 고를 수 있는 답. 단답형이면 비어 있다 */
  public List<String> options() {
    return switch (kind) {
      case OX -> List.of("O", "X");
      case CHOICE -> IntStream.rangeClosed(1, choices.size()).mapToObj(String::valueOf).toList();
      case SHORT -> List.of();
    };
  }

  public boolean isCorrect(String answer) {
    return answers.stream().anyMatch(it -> plain(it).equals(plain(answer)));
  }

  // 띄어쓰기와 대소문자는 보지 않는다. 맥은 한글을 자모로 풀어 보내기도 해서 모양을 맞춘다
  private static String plain(String text) {
    return Normalizer.normalize(text, Normalizer.Form.NFC).replaceAll("\\s", "").toLowerCase();
  }
}
