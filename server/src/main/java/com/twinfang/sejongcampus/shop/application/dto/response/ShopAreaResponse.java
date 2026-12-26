package com.twinfang.sejongcampus.shop.application.dto.response;

import java.util.UUID;

/** hidden은 관리자에게만 참일 수 있다 */
public record ShopAreaResponse(UUID id, String name, boolean hidden) {
}
