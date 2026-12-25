package com.twinfang.sejongcampus.chat.core;

/** JOINED와 LEFT는 서버가, NOTICE는 다른 서비스가 남기는 안내다. HIDDEN은 저장하지 않고, 관리자가 숨긴 메시지를 내용 대신 알릴 때만 쓴다 */
public enum ChatMessageType {
  MESSAGE,
  JOINED,
  LEFT,
  NOTICE,
  HIDDEN
}
