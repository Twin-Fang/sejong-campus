package com.twinfang.sejongcampus.adminalert.application.dto.response;

/** 한 사람에게 보낸 결과. pushed는 푸시를 받은 기기 수다 */
public record AlertDeliveryResponse(MailResult mail, int pushed) {

  public enum MailResult { SENT, OFF, NOT_READY, WRONG_ACCOUNT, FAILED }
}
