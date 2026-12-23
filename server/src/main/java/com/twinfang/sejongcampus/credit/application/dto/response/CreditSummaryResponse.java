package com.twinfang.sejongcampus.credit.application.dto.response;

// 오늘은 한국 시간 자정부터다. todayUsed에는 회수한 크레딧도 들어 있다
public record CreditSummaryResponse(long balance, long todayGiven, long todayUsed, int todayAnswers, int dailyAnswers,
    long memberCount) {
}
