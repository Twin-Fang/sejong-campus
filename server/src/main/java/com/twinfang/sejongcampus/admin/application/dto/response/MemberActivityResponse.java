package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.MemberActivityKind;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 학생이 한 일 하나. title은 대상, detail은 덧붙이는 말, content는 학생이 쓴 글이다. roomId는 채팅일 때만 있다.
 * deletedAt, targetId(그 글의 id), files는 학생이 지운 것에만 있다 */
public record MemberActivityResponse(MemberActivityKind kind, Instant at, UUID memberId, String studentId, String name, String action,
    String title, String detail, String content, UUID roomId, Instant deletedAt, UUID targetId, List<FileResponse> files) {

  public MemberActivityResponse withFiles(List<FileResponse> files) {
    return new MemberActivityResponse(kind, at, memberId, studentId, name, action, title, detail, content, roomId, deletedAt, targetId, files);
  }
}
