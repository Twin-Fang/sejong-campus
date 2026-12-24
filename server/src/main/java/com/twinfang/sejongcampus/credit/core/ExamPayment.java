package com.twinfang.sejongcampus.credit.core;

import java.util.UUID;

// 구매 당시 금액. 모두 양수이고, 판매자가 받은 양은 구매자가 낸 양보다 클 수 없다
public record ExamPayment(UUID buyerId, int paid, int earned, int sellerAmount) {
}
