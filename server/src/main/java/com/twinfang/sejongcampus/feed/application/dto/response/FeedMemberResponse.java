package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.event.core.EventHostType;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/**
 * 피드와 스토리에 보이는 학생이나 단체. 전체 학번은 넣지 않는다.
 * 단체면 official이 있고 memberId는 단체의 id다. 단체를 모르는 이전 앱이 읽다가 멈추지 않게 나머지 값도 채운다
 */
public record FeedMemberResponse(UUID memberId, String name, String admissionYear, String major, Avatar avatar, String photoUrl, Official official) {

  public record Official(EventHostType type, String logoUrl) {
  }

  public FeedMemberResponse(UUID memberId, String name, String admissionYear, String major, Avatar avatar, String photoUrl) {
    this(memberId, name, admissionYear, major, avatar, photoUrl, null);
  }

  public static FeedMemberResponse of(UUID accountId, String name, Official official) {
    return new FeedMemberResponse(accountId, name, "", "공식 계정", Avatar.GATE, null, official);
  }
}
