package com.twinfang.sejongcampus.notification.core;

public enum PushStatus {
  /** 보내고 있거나 다시 보낼 것 */
  PENDING,
  SENT,
  /** 알림을 받을 기기가 없어 알림함에만 남긴 것 */
  NO_DEVICE,
  FAILED,
  /** 결과를 기록하기 전에 보낸 것 */
  UNKNOWN
}
