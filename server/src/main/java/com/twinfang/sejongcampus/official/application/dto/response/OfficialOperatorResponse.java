package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** 단체를 맡은 학생. 같은 단체를 맡은 학생에게만 보인다 */
public record OfficialOperatorResponse(UUID memberId, String name, Avatar avatar, String photoUrl, String role, boolean me) {
}
