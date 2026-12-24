package com.twinfang.sejongcampus.timetable.application.dto.response;

import java.util.List;

// problems가 있으면 저장하지 않았다
public record CurriculumUploadResponse(boolean saved, List<String> problems) {
}
