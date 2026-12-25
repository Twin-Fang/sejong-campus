package com.twinfang.sejongcampus.ecampus.application.dto.response;

import java.time.Instant;
import java.util.List;

/** content는 태그를 뺀 글자이고 줄바꿈이 들어 있다. 그림은 빼고 hasImages로 알린다. attachments는 파일 이름이고 받는 것은 post.url에서 한다 */
public record EcampusPostDetailResponse(EcampusPostResponse post, String courseName, Instant postedAt, String content, List<String> attachments,
    boolean hasImages) {
}
