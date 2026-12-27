package com.twinfang.sejongcampus.groupchat.application.dto.response;

/** path는 링크와 QR에 담을 웹 화면의 주소다. 앞에 웹 주소를 붙여 쓴다. renewable은 내가 링크를 바꿀 수 있는 방장인지다 */
public record TeamInviteLinkResponse(String code, String path, boolean renewable) {
}
