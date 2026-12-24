package com.twinfang.sejongcampus.timetable.application.dto.response;

import java.time.Instant;
import java.util.List;

// uploadedBy와 uploadedAt이 null이면 서버에 든 처음 자료다. unmatched는 이번 학기와 다음 학기 개설 강의에 없는 과목이다
public record CurriculumResponse(String source, List<Integer> years, int courseCount, int checkCount, String uploadedBy,
    Instant uploadedAt, List<String> unmatched) {
}
