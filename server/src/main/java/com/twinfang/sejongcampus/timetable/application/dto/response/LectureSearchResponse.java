package com.twinfang.sejongcampus.timetable.application.dto.response;

import com.twinfang.sejongcampus.timetable.core.Lecture;
import java.util.List;

// lectures는 앞의 일부이고 total은 찾은 강의 전체의 수다
public record LectureSearchResponse(int total, List<Lecture> lectures) {
}
