package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.ecampus.core.PostKind;
import java.time.LocalDate;
import java.util.UUID;

/** postedOn은 올린 날을 모르는 자료면 null이다. readable이면 글 상세에서 내용을 볼 수 있고, 아니면 url로 집현캠퍼스에서 연다 */
public record EcampusPostResponse(UUID id, long courseId, PostKind kind, String title, LocalDate postedOn, boolean unread, boolean readable, String url) {
}
