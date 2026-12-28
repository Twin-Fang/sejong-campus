package com.twinfang.sejongcampus.gather.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 글 하나. members는 글쓴이를 뺀 함께하는 학생이고, 지원받는 글이면 함께하는 학생에게만 온다. applicants는 글쓴이에게만 온다.
 * application은 내가 지원하고 기다릴 때만 있다. removedMembers는 내보내서 다시 들어오지 못하는 학생이고 글쓴이에게만 온다. id는 회원 번호가 아니다. 이름을 가린 학생을 찾을 수 없게 한다
 */
public record GatherResponse(GatherSummaryResponse item, String content, Avatar authorAvatar, String authorPhotoUrl, List<Member> members, List<Applicant> applicants,
    Application application, List<RemovedMember> removedMembers) {

  /** role은 역할이 있는 글에만 있다 */
  public record Member(UUID id, String name, Avatar avatar, String photoUrl, String role, boolean me) {
  }

  /** profileId는 프로필을 공개한 학생만 있다. 지원하면 글쓴이가 프로필을 볼 수 있다고 알린다 */
  public record Applicant(UUID id, String name, Avatar avatar, String photoUrl, UUID roleId, String message, Instant appliedAt, UUID profileId) {
  }

  public record Application(UUID roleId, String message) {
  }

  public record RemovedMember(long id, String name, Avatar avatar, String photoUrl, Instant removedAt) {
  }
}
