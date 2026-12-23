package com.twinfang.sejongcampus.notice.application.dto.response;

import java.util.List;

/** departments: 학과 게시판 글이면 그 학과들, 아니면 null. 화면이 내 학과 글만 고른다 */
public record OpenNoticeResponse(NoticeSummaryResponse notice, List<String> departments) {
}
