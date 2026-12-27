package com.twinfang.sejongcampus.emoticon.application.dto.response;

import java.util.UUID;

/** received는 내가 받았는지다. 기본 묶음은 받지 않아도 쓴다 */
public record EmoticonPackSummaryResponse(UUID id, String name, String maker, String coverUrl, boolean defaultPack, boolean received) {
}
