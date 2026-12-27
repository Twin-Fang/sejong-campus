package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.ecampus.core.CourseInfo;
import java.util.List;

public record CourseInfoResponse(List<CourseInfo> hiddenInfo) {
}
