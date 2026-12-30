package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.Size;

/** 합격한 학생에게 결과와 함께 보낼 말. 불합격한 학생에게는 보이지 않는다. 옛 앱은 보내지 않는다 */
public record RecruitResultRequest(@Size(max = 300, message = "함께 보낼 말은 300자까지 쓸 수 있어요.") String message) {

  public static String messageOf(RecruitResultRequest request) {
    return request == null || request.message() == null || request.message().isBlank() ? null : request.message().strip();
  }
}
