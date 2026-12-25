package com.twinfang.sejongcampus.adminalert.core;

/** 관리자에게 보낼 알림. 메일로도 나가므로 학번, 이름, 글 내용은 넣지 않는다. path는 관리자 화면의 주소다 */
public record AdminAlert(String title, String body, String path) {
}
