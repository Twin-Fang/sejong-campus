package com.twinfang.sejongcampus.notice.application.dto.response;

import java.time.LocalDate;
import java.util.UUID;

/** 지난 공지에서 제목과 게시일만 읽은 것 */
public record NoticePost(UUID id, String title, LocalDate publishedAt, String url) {
}
