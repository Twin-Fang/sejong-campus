package com.twinfang.sejongcampus.event.application.dto.response;

import java.util.List;
import java.util.UUID;

/** 관리자가 보는 단체와 맡은 사람 */
public record EntryGroupResponse(UUID id, String name, List<Manager> managers) {

  public record Manager(UUID memberId, String studentId, String name, String major) {
  }
}
