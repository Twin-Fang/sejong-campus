package com.twinfang.sejongcampus.credit.application.dto.response;

// 크레딧을 받는 방법마다의 금액. 0이면 지금은 주지 않는다. review, like, likeDailyLimit, examUpload는 없앤 보상이라 늘 0이고, 나간 앱이 읽어서 남겨 둔다
public record CreditRewardResponse(int daily, int review, int like, int likeDailyLimit, int examUpload, int examLike, int examSale) {
}
