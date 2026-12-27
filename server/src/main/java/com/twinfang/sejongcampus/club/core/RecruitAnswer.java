package com.twinfang.sejongcampus.club.core;

import java.util.List;
import java.util.UUID;

/** 질문 하나의 답. DB에 JSON으로 저장한다. 글은 하나, 여러 개 고르기는 고른 보기가 모두 values에 있다 */
public record RecruitAnswer(UUID questionId, List<String> values) {
}
