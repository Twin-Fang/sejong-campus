package com.twinfang.sejongcampus.friend.application.dto.response;

import java.util.List;

public record FriendRequestsResponse(List<FriendResponse> received, List<FriendResponse> sent) {
}
