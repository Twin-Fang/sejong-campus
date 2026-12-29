package com.twinfang.sejongcampus.support.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.chat.application.dto.request.OfficialMessageRequest;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.support.application.dto.response.AdminSupportRoomResponse;
import com.twinfang.sejongcampus.support.infrastructure.repository.SupportRoomRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 관리자가 세종캠퍼스 이름으로 학생 한 명과 말한다. 방은 처음 보낼 때 생기고 학생마다 하나다 */
@Service
@RequiredArgsConstructor
@Transactional
public class SupportRoomService {

  private static final String TITLE = "세종캠퍼스";

  private final SupportRoomRepository roomRepository;
  private final ChatRoomService chatRoomService;
  private final ChatMessageService chatMessageService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<AdminSupportRoomResponse> getRooms(int page, int size) {
    return roomRepository.findAll(PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public AdminSupportRoomResponse getRoom(UUID memberId) {
    return roomRepository.find(memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  public void send(UUID memberId, OfficialMessageRequest request, String adminName) {
    AdminSupportRoomResponse room = getRoom(memberId);
    roomRepository.create(memberId);
    UUID chatRoomId = chatRoomService.openWith(ChatRoomKind.SUPPORT_GROUP, memberId, TITLE, memberId);
    if (chatMessageService.sendOfficial(chatRoomId, adminName, request.clientMessageId(), request.content())) {
      adminActionRepository.insert(adminName, AdminActionType.SUPPORT_MESSAGE, room.studentId(), "");
    }
  }

  public void read(UUID memberId, long seq) {
    roomRepository.read(memberId, seq);
  }
}
