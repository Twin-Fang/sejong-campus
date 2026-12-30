package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import java.time.Instant;
import java.util.Set;
import java.util.UUID;

/** lastOpenedAt은 앱에서 관리 화면을 마지막으로 연 때다. 아직 열지 않았으면 null이다 */
public record AppAdminResponse(UUID memberId, String studentId, String name, String major, String registeredBy, Instant registeredAt,
    Instant lastOpenedAt, boolean owner, Set<AdminPermission> permissions) {
}
