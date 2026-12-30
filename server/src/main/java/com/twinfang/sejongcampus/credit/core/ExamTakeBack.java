package com.twinfang.sejongcampus.credit.core;

// 판매자에게서 회수한 양과, 이미 써서 다음 판매 크레딧에서 뺄 양
public record ExamTakeBack(int taken, int shortage) {
}
