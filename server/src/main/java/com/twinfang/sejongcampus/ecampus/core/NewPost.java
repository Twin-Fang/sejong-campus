package com.twinfang.sejongcampus.ecampus.core;

import java.util.UUID;

/** 한 회원에게 알릴 새 글 하나 */
public record NewPost(UUID memberId, UUID id, long courseId, String courseName, PostKind kind, String title) {
}
