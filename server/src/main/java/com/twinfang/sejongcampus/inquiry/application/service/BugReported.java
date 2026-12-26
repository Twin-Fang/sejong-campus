package com.twinfang.sejongcampus.inquiry.application.service;

import java.util.UUID;

/** 학생이 오류를 제보했다 */
public record BugReported(UUID inquiryId) {
}
