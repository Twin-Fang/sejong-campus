package com.twinfang.sejongcampus.chat.core;

/** JOINED와 LEFT는 서버가, NOTICE는 다른 서비스가 남기는 안내다 */
public enum ChatMessageType {
  MESSAGE,
  JOINED,
  LEFT,
  NOTICE
}
