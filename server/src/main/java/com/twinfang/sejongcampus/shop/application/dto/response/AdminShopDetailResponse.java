package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import java.util.List;

public record AdminShopDetailResponse(AdminShopResponse detail, List<AdminShopRequestResponse> requests, List<ShopDealResponse> deals,
    List<AdminShopReviewResponse> reviews, List<ShopReportResponse> reports, List<AdminActionResponse> actions) {
}
