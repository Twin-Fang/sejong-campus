package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.event.core.EventHostType;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.core.OfficialRole;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 관리자가 보는 공식 계정. reportCount는 계정의 신고와 올린 것의 신고를 더한 수이고, reports는 계정의 신고다.
 * purgesAt은 지운 계정의 글을 저절로 완전히 지울 때이고, 이미 완전히 지웠으면 purgedAt이 있다. reports는 목록에서는 비어 있다
 */
public record AdminOfficialResponse(UUID id, EventHostType type, OfficialKind kind, String name, String introduction, String logoUrl,
    Instant stoppedAt, String stopReason, Instant deletedAt, Instant purgesAt, Instant purgedAt, List<Operator> operators, long followerCount,
    long reportCount, List<Report> reports) {

  public record Operator(UUID memberId, String studentId, String name, OfficialRole role) {
  }
}
