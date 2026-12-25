package com.twinfang.sejongcampus.inquiry.application.service;

import java.util.UUID;

record InquiryAnswered(UUID inquiryId, UUID memberId, String answer) {
}
