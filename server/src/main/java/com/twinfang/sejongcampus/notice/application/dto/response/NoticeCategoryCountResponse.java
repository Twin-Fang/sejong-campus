package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;

public record NoticeCategoryCountResponse(Interest category, long count) {
}
