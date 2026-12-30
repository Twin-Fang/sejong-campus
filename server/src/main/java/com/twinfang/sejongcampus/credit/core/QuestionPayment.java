package com.twinfang.sejongcampus.credit.core;

import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import java.time.LocalDate;

// 무료로 물었으면 credit이 null이고, 돌려줄 때 쓸 학번 해시와 쓴 날이 있다
public record QuestionPayment(String studentHash, LocalDate usedOn, CreditHistory credit) {
}
