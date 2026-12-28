package com.twinfang.sejongcampus.appadmin.application.dto.request;

import com.twinfang.sejongcampus.admin.core.MemberSeen;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

/** seen이 없으면 접속으로 거르지 않는다 */
public record AppMemberSearchRequest(@NotNull String query, boolean suspendedOnly, MemberSeen seen, @Min(0) int page) {
}
