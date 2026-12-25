package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.ecampus.core.TaskKind;
import java.time.Instant;
import java.util.UUID;

/** startsAt은 영상에만 있다. endsAt은 마감을 정하지 않은 과제면 null이다. done은 냈거나 다 봤는지이고, 집현캠퍼스가 알려 주지 않으면 null이다 */
public record EcampusTaskResponse(UUID id, long courseId, String courseName, TaskKind kind, String title, Instant startsAt, Instant endsAt,
    Boolean done, String url) {
}
