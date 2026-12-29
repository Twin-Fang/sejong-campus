package com.twinfang.sejongcampus.quiz.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.game.application.service.GameWatchers;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizDetailResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizRoomDetailResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizRoomResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.ReportedQuizResponse;
import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import com.twinfang.sejongcampus.quiz.core.QuizTarget;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.AdminQuizRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRepository;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRoomRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminQuizService {

  private static final int MAX_ACTIONS = 20;

  private final AdminQuizRepository adminQuizRepository;
  private final QuizRepository quizRepository;
  private final QuizRoomRepository roomRepository;
  private final GameWatchers watchers;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<AdminQuizResponse> getQuizzes(boolean reportedOnly, boolean hiddenOnly, String keyword) {
    return adminQuizRepository.findQuizzes(reportedOnly, hiddenOnly, keyword.strip());
  }

  @Transactional(readOnly = true)
  public AdminQuizDetailResponse getQuiz(UUID id) {
    return new AdminQuizDetailResponse(requireQuiz(id), findQuizQuestions(id), adminQuizRepository.findReports(id));
  }

  /** 숨기면 새 방을 열 수 없고 열린 방도 닫힌다. 만든 학생은 계속 보고 고칠 수 있다. 이미 숨겼으면 기록도 남기지 않는다 */
  public void hide(UUID id, String reason, String admin) {
    quizRepository.findForUpdate(id);
    AdminQuizResponse quiz = requireQuiz(id);
    if (quiz.hiddenReason() != null) {
      return;
    }
    adminQuizRepository.closeRooms(id, reason.strip(), true);
    adminQuizRepository.setHidden(id, reason.strip());
    adminQuizRepository.handleReports(id, admin);
    adminActionRepository.insert(admin, AdminActionType.QUIZ_HIDE, quiz.studentId(), quiz.title() + ": " + reason.strip(), id);
  }

  /** 다시 방을 열 수 있고 끝난 방의 지난 결과가 다시 보인다. 숨길 때 닫은 방은 다시 열리지 않는다 */
  public void restore(UUID id, String admin) {
    quizRepository.findForUpdate(id);
    AdminQuizResponse quiz = requireQuiz(id);
    if (quiz.hiddenReason() == null) {
      return;
    }
    adminQuizRepository.setHidden(id, null);
    adminActionRepository.insert(admin, AdminActionType.QUIZ_RESTORE, quiz.studentId(), quiz.title(), id);
  }

  /** 퀴즈는 그대로 두고 신고만 문제없음으로 끝낸다 */
  public void dismissQuizReports(UUID id, String admin) {
    AdminQuizResponse quiz = requireQuiz(id);
    if (adminQuizRepository.handleReports(id, admin)) {
      adminActionRepository.insert(admin, AdminActionType.QUIZ_DISMISS, quiz.studentId(), quiz.title(), id);
    }
  }

  @Transactional(readOnly = true)
  public StoredFile getQuizImage(UUID id, int number) {
    return getImage(findQuizQuestions(id), number);
  }

  @Transactional(readOnly = true)
  public List<AdminQuizRoomResponse> getRooms(boolean reportedOnly) {
    return adminQuizRepository.findRooms(reportedOnly).stream().map(this::withWatchers).toList();
  }

  @Transactional(readOnly = true)
  public AdminQuizRoomDetailResponse getRoom(UUID id) {
    return new AdminQuizRoomDetailResponse(withWatchers(requireRoom(id)), adminQuizRepository.findPlayers(id), roomRepository.findQuestions(id),
        adminQuizRepository.findReports(id));
  }

  /** 닫은 방은 다시 열 수 없고 지난 결과에서도 사라진다. 관리자가 이미 닫았으면 기록도 남기지 않는다 */
  public void closeRoom(UUID id, String reason, String admin) {
    roomRepository.lock(id);
    AdminQuizRoomResponse room = requireRoom(id);
    if (room.closeReason() != null) {
      return;
    }
    adminQuizRepository.closeRoom(id, reason.strip());
    adminQuizRepository.handleReports(id, admin);
    adminActionRepository.insert(admin, AdminActionType.QUIZ_ROOM_CLOSE, studentId(room), room.name() + ": " + reason.strip(), id);
  }

  /** 방은 그대로 두고 신고만 문제없음으로 끝낸다 */
  public void dismissRoomReports(UUID id, String admin) {
    AdminQuizRoomResponse room = requireRoom(id);
    if (adminQuizRepository.handleReports(id, admin)) {
      adminActionRepository.insert(admin, AdminActionType.QUIZ_ROOM_DISMISS, studentId(room), room.name(), id);
    }
  }

  @Transactional(readOnly = true)
  public StoredFile getRoomImage(UUID id, int number) {
    requireRoom(id);
    return getImage(roomRepository.findQuestions(id), number);
  }

  /** 신고된 퀴즈와 방. 앱에서 본다 */
  @Transactional(readOnly = true)
  public Page<ReportedQuizResponse> getReported(boolean open, int page, int size) {
    return adminQuizRepository.findReported(open, PageRequest.of(page, size))
        .map(it -> it.room() ? new ReportedQuizResponse(null, getRoom(it.id())) : new ReportedQuizResponse(getQuiz(it.id()), null));
  }

  /** 앱에서 신고를 처리한다. 닫은 방은 되돌릴 수 없다 */
  public void handleReport(QuizTarget target, UUID id, ReportAction action, String reason, String admin) {
    boolean isRoom = target == QuizTarget.ROOM;
    switch (action) {
      case HIDE -> {
        if (isRoom) {
          closeRoom(id, reason, admin);
        } else {
          hide(id, reason, admin);
        }
      }
      case RESTORE -> {
        if (isRoom) {
          throw new CustomException(ErrorCode.INVALID_REQUEST);
        }
        restore(id, admin);
      }
      case DISMISS -> {
        if (isRoom) {
          dismissRoomReports(id, admin);
        } else {
          dismissQuizReports(id, admin);
        }
      }
    }
  }

  /** 퀴즈와 방을 관리한 최근 기록 */
  @Transactional(readOnly = true)
  public List<AdminActionResponse> getActions() {
    return adminActionRepository.findRecent("QUIZ_", MAX_ACTIONS);
  }

  private List<QuizQuestion> findQuizQuestions(UUID id) {
    return quizRepository.find(id).orElseThrow(this::notFound).questions();
  }

  private StoredFile getImage(List<QuizQuestion> questions, int number) {
    if (number < 1 || number > questions.size() || questions.get(number - 1).imageId() == null) {
      throw notFound();
    }
    return fileService.getQuizImage(questions.get(number - 1).imageId());
  }

  private AdminQuizRoomResponse withWatchers(AdminQuizRoomResponse room) {
    return room.phase() == QuizPhase.CLOSED ? room : new AdminQuizRoomResponse(room.id(), room.code(), room.name(), room.quizId(), room.quizTitle(),
        room.studentId(), room.studentName(), room.nicknameAllowed(), room.hostPlays(), room.phase(), room.round(), room.number(), room.questionCount(),
        room.playerCount(), watchers.see(room.id(), null), room.reportCount(), room.openReportCount(), room.closeReason(), room.createdAt());
  }

  private String studentId(AdminQuizRoomResponse room) {
    return room.studentId() == null ? "" : room.studentId();
  }

  private AdminQuizResponse requireQuiz(UUID id) {
    return adminQuizRepository.findQuiz(id).orElseThrow(this::notFound);
  }

  private AdminQuizRoomResponse requireRoom(UUID id) {
    return adminQuizRepository.findRoom(id).orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
