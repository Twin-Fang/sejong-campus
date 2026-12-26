package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.promotion.core.Prize;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionStage;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.GifticonRepository.GifticonAdminRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository.DrawRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerPersonRow;
import java.util.List;

/** 관리자가 보는 이벤트 하나. 기프티콘은 끝 네 자리만 있고 비어 있으면 이미지다 */
public record AdminPromotionResponse(Promotion promotion, PromotionStage stage, String imageUrl, int participants, int alarms, List<Prize> prizes,
    List<GifticonAdminRow> gifticons, List<WinnerPersonRow> winners, List<DrawRow> draws) {
}
