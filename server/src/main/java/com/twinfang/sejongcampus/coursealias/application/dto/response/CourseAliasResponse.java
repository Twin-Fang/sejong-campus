package com.twinfang.sejongcampus.coursealias.application.dto.response;

import java.time.Instant;
import java.util.List;

// edited는 관리자가 고친 과목이다
public record CourseAliasResponse(String courseName, List<String> aliases, boolean edited, Instant updatedAt) {
}
