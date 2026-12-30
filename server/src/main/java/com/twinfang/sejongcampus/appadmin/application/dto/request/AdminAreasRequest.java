package com.twinfang.sejongcampus.appadmin.application.dto.request;

import com.twinfang.sejongcampus.admin.core.AdminArea;
import jakarta.validation.constraints.NotNull;
import java.util.Set;

public record AdminAreasRequest(@NotNull Set<@NotNull AdminArea> areas) {
}
