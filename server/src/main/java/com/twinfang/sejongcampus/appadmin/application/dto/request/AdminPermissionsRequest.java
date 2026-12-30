package com.twinfang.sejongcampus.appadmin.application.dto.request;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import jakarta.validation.constraints.NotNull;
import java.util.Set;

public record AdminPermissionsRequest(@NotNull Set<@NotNull AdminPermission> permissions) {
}
