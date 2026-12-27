package com.twinfang.sejongcampus.feed.application.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

/** value는 설문이면 고른 보기의 순서(0부터), 이모지 막대면 0~100이다. 공감에는 없다 */
public record StickerAnswerRequest(@Min(0) @Max(100) Integer value) {
}
