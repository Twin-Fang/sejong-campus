package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatActivity;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedShareRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedShareResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedShareResponse.Result;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.friend.application.service.FriendService;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 글과 스토리를 채팅으로 보낸다. 한 곳에서 실패해도 나머지에는 보내도록 트랜잭션은 받는 곳마다 따로 연다 */
@Service
@RequiredArgsConstructor
public class FeedShareService {

  private final FeedAccess access;
  private final CommunityRestrictionService restrictionService;
  private final FriendService friendService;
  private final ChatMessageService chatMessageService;
  private final ChatActivity chatActivity;

  public FeedShareResponse sharePost(UUID id, UUID memberId, FeedShareRequest request) {
    access.requireVisible(FeedTarget.FEED_POST, id, memberId);
    return share(ChatShareType.FEED_POST, id, memberId, request);
  }

  public FeedShareResponse shareStory(UUID id, UUID memberId, FeedShareRequest request) {
    access.requireVisible(FeedTarget.STORY, id, memberId);
    return share(ChatShareType.STORY, id, memberId, request);
  }

  private FeedShareResponse share(ChatShareType type, UUID id, UUID memberId, FeedShareRequest request) {
    restrictionService.requireWritable(memberId);
    return new FeedShareResponse(Stream.concat(
        request.roomIds().stream().map(roomId -> send(type, id, memberId, request, roomId, null)),
        request.friendIds().stream().map(friendId -> send(type, id, memberId, request, null, friendId))).toList());
  }

  private Result send(ChatShareType type, UUID id, UUID memberId, FeedShareRequest request, UUID pickedRoomId, UUID friendId) {
    UUID roomId = pickedRoomId;
    try {
      chatActivity.requireNotFlooding(memberId);
      if (friendId != null) {
        roomId = friendService.openChat(memberId, friendId);
      }
      chatMessageService.share(roomId, memberId, request.clientMessageId(), request.content(), type, id);
      return new Result(roomId, friendId, true, null);
    } catch (CustomException e) {
      return new Result(roomId, friendId, false, e.getMessage());
    }
  }
}
