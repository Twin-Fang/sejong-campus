package com.twinfang.sejongcampus.chat.application.dto.response;

import java.time.Instant;
import java.util.List;

/** 신고된 메시지의 앞뒤 대화. 먼저 보낸 것부터다 */
public record ReportedMessageContextResponse(List<Message> before, List<Message> after) {

  public enum Sender {
    REPORTED, OTHER, WITHDRAWN
  }

  /** 누가 보냈는지는 신고된 학생인지 아닌지만 알린다. 사진과 문서는 몇 개인지만 준다 */
  public record Message(Sender sender, String content, int photoCount, int documentCount, Instant createdAt) {
  }
}
