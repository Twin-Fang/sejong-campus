package com.twinfang.sejongcampus.notice.application.dto.response;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** 곧 올라올 것 같은 공지. id와 url은 가장 최근에 올라온 글, postedDates는 근거가 된 지난 게시일(최신순)이다 */
public record UpcomingNoticeResponse(UUID id, String name, String source, String url, List<LocalDate> postedDates) {
}
