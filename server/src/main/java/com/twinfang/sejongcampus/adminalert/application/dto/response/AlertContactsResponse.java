package com.twinfang.sejongcampus.adminalert.application.dto.response;

import java.util.List;
import java.util.UUID;

/** mailReady는 보내는 메일 계정을 설정에 넣었는지다 */
public record AlertContactsResponse(boolean mailReady, List<ContactResponse> contacts) {

  /** devices는 그 학번으로 로그인한 앱 기기의 수다. 가입하지 않은 학번이면 null이다 */
  public record ContactResponse(UUID id, String name, String email, String studentId, boolean mailEnabled, boolean pushEnabled, Integer devices) {
  }
}
