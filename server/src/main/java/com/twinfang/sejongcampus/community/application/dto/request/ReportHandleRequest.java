package com.twinfang.sejongcampus.community.application.dto.request;

import com.twinfang.sejongcampus.community.core.ReportAction;
import jakarta.validation.constraints.NotNull;

public record ReportHandleRequest(@NotNull ReportAction action) {
}
