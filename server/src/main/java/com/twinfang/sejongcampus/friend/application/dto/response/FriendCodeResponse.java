package com.twinfang.sejongcampus.friend.application.dto.response;

import java.time.Instant;

/** path는 QR에 담을 웹 화면의 주소다. 앞에 웹 주소를 붙여 쓴다 */
public record FriendCodeResponse(String code, String path, Instant expiresAt) {
}
