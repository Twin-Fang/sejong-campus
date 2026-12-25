package com.twinfang.sejongcampus.market.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository.Applicant;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository.Detail;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 장터 글의 채팅방. 중고거래와 심부름은 1:1, 공동구매와 같이 먹기는 글마다 하나인 단체방이다. 글을 잠근 뒤에 부른다 */
@Component
@RequiredArgsConstructor
class MarketChat {

  private final ChatRoomService chatRoomService;
  private final MarketItemRepository marketItemRepository;

  static boolean isGroup(MarketType type) {
    return type == MarketType.GROUP_BUY || type == MarketType.MEAL;
  }

  /** 읽는 학생이 이 글로 대화할 방 */
  UUID open(Detail detail, UUID memberId) {
    MarketType type = detail.item().type();
    if (isGroup(type)) {
      if (!detail.mine() && !detail.item().joined()) {
        throw new CustomException(ErrorCode.MARKET_CHAT_UNAVAILABLE);
      }
      return enterGroup(detail, memberId);
    }
    if (type == MarketType.ERRAND) {
      return openErrand(detail, memberId);
    }
    if (detail.mine()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    // 거래가 끝나기 전에 만든 방은 계속 열린다
    if (detail.item().closed()
        && chatRoomService.findDirect(ChatRoomKind.MARKET_DIRECT, detail.item().id(), memberId, detail.authorId()).isEmpty()) {
      throw new CustomException(ErrorCode.MARKET_CLOSED);
    }
    UUID roomId = openDirect(detail, participant(memberId), author(detail));
    if (!detail.item().closed()) {
      chatRoomService.recallPeer(roomId, memberId);
    }
    return roomId;
  }

  UUID enterGroup(Detail detail, UUID memberId) {
    return chatRoomService.openGroup(ChatRoomKind.MARKET_GROUP, detail.item().id(), detail.item().title(),
        memberId.equals(detail.authorId()) ? author(detail) : participant(memberId));
  }

  void removeFromGroup(UUID postId, UUID memberId) {
    chatRoomService.findRooms(ChatRoomKind.MARKET_GROUP, postId).forEach(roomId -> chatRoomService.remove(roomId, memberId));
  }

  /** 맡은 학생과의 방을 열고, 먼저 맡았던 학생의 방에는 바뀐 것을 알린다. previousId는 없으면 null이다 */
  void assignErrand(Detail detail, UUID selectedId, UUID previousId) {
    if (previousId != null) {
      chatRoomService.findDirect(ChatRoomKind.MARKET_DIRECT, detail.item().id(), detail.authorId(), previousId)
          .ifPresent(roomId -> chatRoomService.notice(roomId, "다른 학생이 심부름을 맡기로 했어요"));
    }
    chatRoomService.notice(openDirect(detail, author(detail), participant(selectedId)), "심부름을 맡을 학생을 정했어요. 여기서 이야기해 보세요");
  }

  /** 이 글로 대화한 모든 방에 남긴다 */
  void notice(UUID postId, MarketType type, String content) {
    chatRoomService.findRooms(isGroup(type) ? ChatRoomKind.MARKET_GROUP : ChatRoomKind.MARKET_DIRECT, postId)
        .forEach(roomId -> chatRoomService.notice(roomId, content));
  }

  private UUID openErrand(Detail detail, UUID memberId) {
    if (!detail.mine()) {
      if (!detail.item().selected()) {
        throw new CustomException(ErrorCode.MARKET_CHAT_UNAVAILABLE, "심부름을 맡으면 글쓴이와 대화할 수 있어요.");
      }
      return openDirect(detail, participant(memberId), author(detail));
    }
    UUID selectedId = marketItemRepository.findApplicants(detail.item().id()).stream()
        .filter(Applicant::selected).findFirst().map(Applicant::memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.MARKET_CHAT_UNAVAILABLE, "심부름을 맡을 학생을 고르면 대화할 수 있어요."));
    return openDirect(detail, author(detail), participant(selectedId));
  }

  private UUID openDirect(Detail detail, ChatEntrant opener, ChatEntrant peer) {
    return chatRoomService.openDirect(ChatRoomKind.MARKET_DIRECT, detail.item().id(), detail.item().title(), opener, peer);
  }

  private ChatEntrant author(Detail detail) {
    return new ChatEntrant(detail.authorId(), detail.authorDisplay());
  }

  // 글쓴이가 보는 참여자 목록과 같은 만큼만 이름을 보여 준다
  private ChatEntrant participant(UUID memberId) {
    return new ChatEntrant(memberId, AuthorDisplay.PARTIAL);
  }
}
