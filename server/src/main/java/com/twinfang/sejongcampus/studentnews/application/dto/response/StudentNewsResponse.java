package com.twinfang.sejongcampus.studentnews.application.dto.response;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsKind;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** mine이면 고치고 내릴 수 있다. 포스터는 /api/student-news/{id}/posters/{posterId}로 받는다 */
public record StudentNewsResponse(UUID id, StudentNewsKind kind, String title, Instant startsAt, Instant endsAt, String place, String description,
    String linkUrl, List<UUID> posterIds, Host host, boolean ended, boolean saved, boolean mine, boolean reported) {

  /** 올린 이름. club과 member 가운데 하나만 있고, 둘 다 없으면 세종캠퍼스다 */
  public record Host(Club club, FeedMemberResponse member) {

    /** logoUrl은 로고가 없으면 null이다 */
    public record Club(UUID id, String name, String logoUrl) {

    }
  }

  public static StudentNewsResponse of(UUID id, StudentNewsContent it, Host host, boolean saved, boolean mine, boolean reported) {
    return new StudentNewsResponse(id, it.kind(), it.title(), it.startsAt(), it.endsAt(), it.place(), it.description(), it.linkUrl(), it.posterIds(),
        host, !it.endsAt().isAfter(Instant.now()), saved, mine, reported);
  }
}
