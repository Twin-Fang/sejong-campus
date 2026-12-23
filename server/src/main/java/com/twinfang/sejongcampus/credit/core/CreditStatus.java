package com.twinfang.sejongcampus.credit.core;

// dailyReward는 이번 접속으로 받은 일일 보상이고, 이미 받았으면 0이다
public record CreditStatus(int balance, int questions, int dailyReward) {
}
