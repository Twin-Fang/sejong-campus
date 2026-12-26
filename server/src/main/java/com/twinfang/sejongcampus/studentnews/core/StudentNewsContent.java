package com.twinfang.sejongcampus.studentnews.core;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 올리는 사람이 적는 내용. 첫 포스터가 목록에 보인다 */
public record StudentNewsContent(StudentNewsKind kind, String title, Instant startsAt, Instant endsAt, String place, String description, String linkUrl,
    List<UUID> posterIds) {

}
