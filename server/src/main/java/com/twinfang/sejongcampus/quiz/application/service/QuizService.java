package com.twinfang.sejongcampus.quiz.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRequest;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResponse.Missing;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizSummaryResponse;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.AdminQuizRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRepository.QuizRow;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository;
import jakarta.validation.Valid;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;

/** 퀴즈를 만들고 고친다. 웹과 앱 말고도 부르는 곳이 생기므로 받은 값과 만든 학생인지를 모두 여기서 확인한다 */
@Service
@RequiredArgsConstructor
@Transactional
@Validated
public class QuizService {

  private static final int MAX_QUIZZES = 200;

  private final QuizRepository quizRepository;
  private final QuizRoomRepository roomRepository;
  private final AdminQuizRepository adminQuizRepository;
  private final CommunityRestrictionService restrictionService;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public List<QuizSummaryResponse> getQuizzes(UUID memberId) {
    return quizRepository.findSummaries(memberId);
  }

  /** 남의 퀴즈와 없는 퀴즈를 구분해 알리지 않는다 */
  @Transactional(readOnly = true)
  public QuizResponse getQuiz(UUID memberId, UUID id) {
    return toResponse(quizRepository.find(id).filter(it -> it.ownerId().equals(memberId)).orElseThrow(this::notFound));
  }

  public QuizResponse create(UUID memberId, @Valid QuizRequest request) {
    restrictionService.requireWritable(memberId);
    requireSeconds(request);
    if (quizRepository.count(memberId) >= MAX_QUIZZES) {
      throw new CustomException(ErrorCode.TOO_MANY_QUIZZES);
    }
    UUID id = quizRepository.create(memberId, request.title().strip(), request.questions());
    if (!imageIds(request.questions()).isEmpty()) {
      syncImages(memberId);
    }
    return getQuiz(memberId, id);
  }

  /** 완성한 퀴즈도 고친 뒤에 빠진 것이 생기면 만드는 중으로 돌아간다 */
  public QuizResponse update(UUID memberId, UUID id, @Valid QuizRequest request) {
    return save(memberId, id, request, true);
  }

  /** AI가 고친 퀴즈는 학생이 다시 확인하도록 늘 만드는 중으로 돌린다. 이미 연 방은 문제를 따로 갖고 있어 그대로다 */
  public QuizResponse updateAsDraft(UUID memberId, UUID id, @Valid QuizRequest request) {
    return save(memberId, id, request, false);
  }

  private QuizResponse save(UUID memberId, UUID id, QuizRequest request, boolean keepsCompleted) {
    restrictionService.requireWritable(memberId);
    requireSeconds(request);
    QuizRow quiz = requireMine(memberId, id);
    String title = request.title().strip();
    requireUnchanged(quiz, title, request);
    quizRepository.update(id, title, request.questions(), keepsCompleted && quiz.completed() && findMissing(title, request.questions()).isEmpty());
    if (!imageIds(quiz.questions()).equals(imageIds(request.questions()))) {
      syncImages(memberId);
    }
    return getQuiz(memberId, id);
  }

  public QuizResponse complete(UUID memberId, UUID id) {
    QuizRow quiz = requireMine(memberId, id);
    List<Missing> missing = findMissing(quiz.title(), quiz.questions());
    if (!missing.isEmpty()) {
      throw new CustomException(ErrorCode.QUIZ_INCOMPLETE, missing.getFirst().message());
    }
    quizRepository.complete(id);
    return getQuiz(memberId, id);
  }

  /** 이미 연 방과 지난 결과는 남는다. 숨긴 퀴즈면 지워도 다시 보이지 않게 방까지 닫는다 */
  public void delete(UUID memberId, UUID id) {
    QuizRow quiz = requireMine(memberId, id);
    if (quiz.hiddenReason() != null) {
      adminQuizRepository.closeRooms(id, quiz.hiddenReason(), false);
    }
    quizRepository.delete(id);
    if (!imageIds(quiz.questions()).isEmpty()) {
      syncImages(memberId);
    }
  }

  @Scheduled(initialDelayString = "PT3M", fixedDelayString = "PT1H")
  public void cleanRooms() {
    roomRepository.releaseCodes();
    roomRepository.deleteOld().stream().filter(Objects::nonNull).distinct().forEach(this::syncImages);
  }

  QuizRow requireMine(UUID memberId, UUID id) {
    return quizRepository.findForUpdate(id).filter(it -> it.ownerId().equals(memberId)).orElseThrow(this::notFound);
  }

  // 방은 퀴즈의 사진을 함께 쓴다. 퀴즈에서 뺀 사진도 방에 남아 있으면 지우지 않는다
  private void syncImages(UUID memberId) {
    fileService.replace(FilePurpose.QUIZ_IMAGE, memberId, memberId, quizRepository.findImageIds(memberId));
  }

  private Set<UUID> imageIds(List<QuizQuestion> questions) {
    return questions.stream().map(QuizQuestion::imageId).filter(Objects::nonNull).collect(Collectors.toSet());
  }

  // 저장한 뒤 답을 받지 못한 화면은 같은 내용을 다시 보낸다. 덮어쓸 것이 없으므로 받는다
  private void requireUnchanged(QuizRow quiz, String title, QuizRequest request) {
    boolean isSame = title.equals(quiz.title()) && request.questions().equals(quiz.questions());
    if (request.updatedAt() != null && !request.updatedAt().equals(quiz.updatedAt()) && !isSame) {
      throw new CustomException(ErrorCode.QUIZ_CHANGED);
    }
  }

  private void requireSeconds(QuizRequest request) {
    if (!request.questions().stream().allMatch(it -> QuizQuestion.SECONDS.contains(it.seconds()))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "푸는 시간은 10초, 20초, 30초, 45초, 60초 가운데 골라 주세요.");
    }
  }

  private List<Missing> findMissing(String title, List<QuizQuestion> questions) {
    List<Missing> missing = new ArrayList<>();
    if (title.isBlank()) {
      missing.add(new Missing(null, "퀴즈 제목을 적어 주세요."));
    }
    if (questions.isEmpty()) {
      missing.add(new Missing(null, "문제를 하나 이상 더해 주세요."));
    }
    for (int i = 0; i < questions.size(); i++) {
      int number = i + 1;
      questions.get(i).findMissing(number).ifPresent(it -> missing.add(new Missing(number, it)));
    }
    return missing;
  }

  private QuizResponse toResponse(QuizRow quiz) {
    return new QuizResponse(quiz.id(), quiz.title(), quiz.questions(), quiz.completed(), findMissing(quiz.title(), quiz.questions()), quiz.hiddenReason(),
        quiz.lastOpenedAt(), quiz.updatedAt());
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
