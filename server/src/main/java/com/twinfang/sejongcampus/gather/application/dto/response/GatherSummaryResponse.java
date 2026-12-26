package com.twinfang.sejongcampus.gather.application.dto.response;

import com.twinfang.sejongcampus.gather.core.GatherType;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 목록의 글. participantCount는 글쓴이까지 함께하는 학생, applicantCount는 지원하고 기다리는 학생의 수다.
 * finished는 글쓴이나 관리자가 끝냈는지, closed는 거기에 인원이 찼거나 때가 지난 것까지 더한 것이다.
 * joined는 내가 함께하는지, applied는 지원하고 기다리는지, removed는 글쓴이가 나를 내보내 다시 참여할 수 없는지다. departure부터 fare까지는 택시, courseName과 section은 강의 팀플에만 있다
 */
public record GatherSummaryResponse(UUID id, GatherType type, String title, String author, Instant createdAt, boolean approval,
    int capacity, int participantCount, int applicantCount, Instant deadline, String place, boolean finished, boolean closed,
    boolean mine, boolean joined, boolean applied, boolean removed, String departure, String destination, Integer fare,
    String courseName, String section, boolean sectionOnly, List<Role> roles) {

  /** count는 이 역할을 맡은 학생의 수다 */
  public record Role(UUID id, String name, int capacity, int count) {
  }

  public GatherSummaryResponse withRoles(List<Role> roles) {
    return new GatherSummaryResponse(id, type, title, author, createdAt, approval, capacity, participantCount, applicantCount, deadline, place,
        finished, closed, mine, joined, applied, removed, departure, destination, fare, courseName, section, sectionOnly, roles);
  }
}
