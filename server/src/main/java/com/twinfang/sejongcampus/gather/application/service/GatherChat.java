package com.twinfang.sejongcampus.gather.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.gather.core.GatherType;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository.Detail;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 글마다 하나인 단체 채팅방. 첫 학생이 함께하게 될 때 열린다. 글을 잠근 뒤에 부른다 */
@Component
@RequiredArgsConstructor
class GatherChat {

  private static final ChatRoomKind KIND = ChatRoomKind.GATHER_GROUP;

  private final ChatRoomService chatRoomService;

  static String titleOf(GatherType type, String title, String destination) {
    return type == GatherType.TAXI ? destination + " 택시" : title;
  }

  void enter(Detail detail, UUID memberId) {
    // 스스로 나간 글쓴이를 다시 불러들이지 않게 처음에만 넣는다
    if (chatRoomService.findRooms(KIND, detail.item().id()).isEmpty()) {
      open(detail, new ChatEntrant(detail.authorId(), detail.authorDisplay()));
    }
    open(detail, new ChatEntrant(memberId, AuthorDisplay.PARTIAL));
  }

  /** 읽는 학생이 들어갈 방. 글쓴이와 함께하는 학생만 들어간다 */
  UUID openFor(Detail detail, UUID memberId) {
    if (detail.item().mine()) {
      if (detail.item().participantCount() < 2 && chatRoomService.findRooms(KIND, detail.item().id()).isEmpty()) {
        throw new CustomException(ErrorCode.MARKET_CHAT_UNAVAILABLE, "함께할 학생이 생기면 채팅방이 열려요.");
      }
      return open(detail, new ChatEntrant(memberId, detail.authorDisplay()));
    }
    if (!detail.item().joined()) {
      throw new CustomException(ErrorCode.MARKET_CHAT_UNAVAILABLE);
    }
    return open(detail, new ChatEntrant(memberId, AuthorDisplay.PARTIAL));
  }

  void remove(UUID postId, UUID memberId) {
    chatRoomService.findRooms(KIND, postId).forEach(roomId -> chatRoomService.remove(roomId, memberId));
  }

  void rename(UUID postId, String title) {
    chatRoomService.rename(KIND, postId, title);
  }

  void notice(UUID postId, String content) {
    chatRoomService.findRooms(KIND, postId).forEach(roomId -> chatRoomService.notice(roomId, content));
  }

  private UUID open(Detail detail, ChatEntrant entrant) {
    return chatRoomService.openGroup(KIND, detail.item().id(),
        titleOf(detail.item().type(), detail.item().title(), detail.item().destination()), entrant);
  }
}
