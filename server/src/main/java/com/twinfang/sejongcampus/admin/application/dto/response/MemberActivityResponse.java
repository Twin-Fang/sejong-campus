package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.MemberActivityKind;
import java.time.Instant;
import java.util.UUID;

/** 학생이 한 일 하나. title은 대상, detail은 덧붙이는 말, content는 학생이 쓴 글이다. roomId는 채팅일 때만 있다 */
public record MemberActivityResponse(MemberActivityKind kind, Instant at, UUID memberId, String studentId, String name, String action,
    String title, String detail, String content, UUID roomId) {
}
