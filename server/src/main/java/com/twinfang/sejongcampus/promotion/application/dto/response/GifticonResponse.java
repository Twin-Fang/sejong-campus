package com.twinfang.sejongcampus.promotion.application.dto.response;

import java.time.LocalDate;

/** 받은 학생에게만 준다. code가 null이면 이미지로 받은 것이라 image 주소에서 그림을 받는다 */
public record GifticonResponse(String prizeName, String code, boolean image, String usePlace, LocalDate useUntil, boolean used) {
}
