package com.twinfang.sejongcampus.game.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameResponse;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomDetailResponse;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomResponse;
import com.twinfang.sejongcampus.game.core.GameType;
import com.twinfang.sejongcampus.game.infrastructure.repository.AdminGameRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameRoomRepository;
import java.util.Arrays;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminGameService {

  private static final String RESTING = "잠시 쉬는 게임이에요. 다른 게임은 할 수 있어요.";
  private static final int MAX_ACTIONS = 20;

  private final AdminGameRepository adminGameRepository;
  private final GameRoomRepository roomRepository;
  private final GameWatchers watchers;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<AdminGameResponse> getGames() {
    Set<GameType> disabled = adminGameRepository.findDisabled();
    return Arrays.stream(GameType.values()).map(it -> adminGameRepository.count(it, !disabled.contains(it))).toList();
  }

  /** 끄면 새 방을 열 수 없고, 그 게임을 하던 방은 이번 결과까지 보이고 닫힌다 */
  public void setEnabled(GameType game, boolean enabled, String admin) {
    adminGameRepository.setEnabled(game, enabled);
    if (!enabled) {
      adminGameRepository.closeAll(game, RESTING, admin);
    }
    adminActionRepository.insert(admin, enabled ? AdminActionType.GAME_ON : AdminActionType.GAME_OFF, game.getLabel());
  }

  @Transactional(readOnly = true)
  public List<AdminGameRoomResponse> getRooms(boolean reportedOnly) {
    return adminGameRepository.findRooms(reportedOnly).stream().map(this::withWatchers).toList();
  }

  @Transactional(readOnly = true)
  public AdminGameRoomDetailResponse getRoom(UUID id) {
    AdminGameRoomResponse room = requireRoom(id);
    return new AdminGameRoomDetailResponse(withWatchers(room), roomRepository.find(id).orElseThrow(this::notFound).setup(),
        adminGameRepository.findParticipants(id), adminGameRepository.findSpins(id), adminGameRepository.findReports(id));
  }

  /** 닫은 방은 다시 열 수 없다. 이미 닫혔으면 기록도 남기지 않는다 */
  public void close(UUID id, String reason, String admin) {
    roomRepository.lock(id);
    AdminGameRoomResponse room = requireRoom(id);
    if (room.closed()) {
      return;
    }
    adminGameRepository.close(id, reason.strip());
    adminGameRepository.handleReports(id, admin);
    adminActionRepository.insert(admin, AdminActionType.GAME_ROOM_CLOSE, room.studentId() == null ? "" : room.studentId(),
        room.name() + ": " + reason.strip());
  }

  /** 방은 그대로 두고 신고만 문제없음으로 끝낸다. 처리 전인 신고가 없으면 기록도 남기지 않는다 */
  public void dismissReports(UUID id, String admin) {
    AdminGameRoomResponse room = requireRoom(id);
    if (adminGameRepository.handleReports(id, admin)) {
      adminActionRepository.insert(admin, AdminActionType.GAME_ROOM_DISMISS, room.studentId() == null ? "" : room.studentId(), room.name());
    }
  }

  /** 게임, 방, 음식을 관리한 최근 기록 */
  @Transactional(readOnly = true)
  public List<AdminActionResponse> getActions() {
    return adminActionRepository.findRecent("GAME_", MAX_ACTIONS);
  }

  private AdminGameRoomResponse withWatchers(AdminGameRoomResponse room) {
    return room.closed() ? room : new AdminGameRoomResponse(room.id(), room.code(), room.name(), room.game(), room.studentId(), room.studentName(),
        room.participantCount(), watchers.see(room.id(), null), room.reportCount(), room.openReportCount(), room.spinCount(), false, room.closeReason(), room.createdAt());
  }

  private AdminGameRoomResponse requireRoom(UUID id) {
    return adminGameRepository.findRoom(id).orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
