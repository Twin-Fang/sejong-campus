package com.twinfang.sejongcampus.adminalert.core;

/** 관리자에게 보낼 알림. 메일로도 나가므로 학번, 이름, 글 내용은 넣지 않는다. path는 웹 관리자 화면의 주소이고, appPath는 앱에서 열 관리 화면이다 */
public record AdminAlert(String title, String body, String path, String appPath) {

  /** 앱에 처리할 화면이 없어 관리 첫 화면을 여는 알림 */
  public AdminAlert(String title, String body, String path) {
    this(title, body, path, "/admin");
  }
}
