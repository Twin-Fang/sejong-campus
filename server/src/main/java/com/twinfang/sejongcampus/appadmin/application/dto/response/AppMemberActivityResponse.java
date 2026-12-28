package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.MemberActivityResponse;
import java.time.Instant;

/** 앱에서 보는 학생의 활동 하나. deletedAt은 학생이 지운 것에만 있다 */
public record AppMemberActivityResponse(Instant at, String action, String title, String detail, String content, Instant deletedAt) {

  public static AppMemberActivityResponse of(MemberActivityResponse activity) {
    return new AppMemberActivityResponse(activity.at(), activity.action(), activity.title(), activity.detail(),
        activity.content(), activity.deletedAt());
  }
}
