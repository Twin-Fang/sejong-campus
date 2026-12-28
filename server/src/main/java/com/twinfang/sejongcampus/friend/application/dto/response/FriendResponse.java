package com.twinfang.sejongcampus.friend.application.dto.response;

import com.twinfang.sejongcampus.friend.core.FriendRelation;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** 다른 학생에게 보이는 값만 담는다. 전체 학번은 넣지 않는다 */
public record FriendResponse(UUID memberId, String name, String admissionYear, String major, Avatar avatar, String photoUrl, FriendRelation relation) {
}
