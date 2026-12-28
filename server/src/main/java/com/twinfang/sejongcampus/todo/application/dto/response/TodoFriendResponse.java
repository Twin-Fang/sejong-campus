package com.twinfang.sejongcampus.todo.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** doneCount는 친구에게 공개한 할 일 가운데 오늘 한 수다 */
public record TodoFriendResponse(UUID memberId, String name, String admissionYear, String major, Avatar avatar, String photoUrl, int doneCount) {
}
