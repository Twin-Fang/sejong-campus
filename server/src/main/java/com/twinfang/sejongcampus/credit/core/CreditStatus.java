package com.twinfang.sejongcampus.credit.core;

// questions는 무료 질문까지 더해 지금 할 수 있는 질문 수다. dailyReward는 이번 접속으로 받은 일일 보상이고, 이미 받았으면 0이다
public record CreditStatus(int balance, int questions, int dailyReward, int freeQuestions) {
}
