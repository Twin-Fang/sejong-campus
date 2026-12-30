package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.Instant;
import java.util.List;

/** 공부한 참여 학생이 requiredCount명 이상인 묶음의 순위. mine은 순위에 들지 못해도 있고, 참여하지 않았거나 내 학과나 학년을 모르면 null이다 */
public record StudyGroupRankingResponse(boolean joined, boolean excluded, Instant now, Instant from, int requiredCount, List<Group> entries,
    Group mine) {

  /** averageSeconds는 그 기간에 공부한 참여 학생 한 사람의 평균이다. 학생이 모자라면 rank가 null이다 */
  public record Group(Integer rank, String name, long averageSeconds, int studentCount, boolean mine) {
  }
}
